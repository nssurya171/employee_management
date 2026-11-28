<?php

namespace App\Services\Agent\Llm;

use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Factory as HttpFactory;
use Illuminate\Http\Client\RequestException;
use Illuminate\Http\Client\Response;

/**
 * Google Gemini generateContent API with function calling.
 * Docs: https://ai.google.dev/gemini-api/docs/function-calling
 *
 * The key goes in the x-goog-api-key header (not the URL) so it never ends
 * up in logs, exception messages or proxies' access logs.
 */
class GeminiClient implements LlmClient
{
    public function __construct(
        private readonly HttpFactory $http,
        private readonly ?string $apiKey,
        private readonly string $model,
        private readonly string $baseUrl,
        private readonly int $timeout = 20,
        private readonly int $connectTimeout = 5,
        /** @var list<int> Wait before each retry, in ms. */
        private readonly array $retryDelaysMs = [500, 1500],
    ) {}

    public function model(): string
    {
        return $this->model;
    }

    public function generate(string $system, array $messages, array $tools): LlmResponse
    {
        if (blank($this->apiKey)) {
            throw new LlmException('LLM_API_KEY is not configured.');
        }

        $payload = array_filter([
            'systemInstruction' => ['parts' => [['text' => $system]]],
            'contents' => array_map($this->toContent(...), $messages),
            'tools' => $tools === [] ? null : [['functionDeclarations' => array_map($this->toDeclaration(...), $tools)]],
            'generationConfig' => ['temperature' => 0],
        ]);

        try {
            $response = $this->http
                ->withHeaders(['x-goog-api-key' => $this->apiKey])
                ->acceptJson()
                ->asJson()
                ->connectTimeout($this->connectTimeout)
                ->timeout($this->timeout)
                // Gemini returns 500/503 when overloaded; Google recommends retrying.
                // 429 (quota) is not retried: waiting a second won't help.
                ->retry(
                    $this->retryDelaysMs,
                    when: fn ($e) => $e instanceof RequestException && in_array($e->response->status(), [500, 503], true),
                    throw: false,
                )
                ->post(rtrim($this->baseUrl, '/')."/models/{$this->model}:generateContent", $payload);
        } catch (ConnectionException $e) {
            // Timeouts land here (cURL error 28). Another model may answer.
            throw new LlmException(
                "Could not reach Gemini ({$this->model}): ".$e->getMessage(),
                modelUnavailable: true,
                previous: $e,
            );
        }

        if ($response->failed()) {
            throw new LlmException(
                $this->errorMessage($response),
                modelUnavailable: $response->status() === 503, // overloaded, after retries
            );
        }

        return $this->parse($response->json() ?? []);
    }

    /**
     * @return array<string, mixed>
     */
    private function toContent(Message $message): array
    {
        return match ($message->role) {
            'user' => ['role' => 'user', 'parts' => [['text' => $message->text]]],

            // Send the model's own content back unchanged (keeps thoughtSignature).
            'assistant' => $message->response?->raw ?? [
                'role' => 'model',
                'parts' => [
                    ...($message->text !== null ? [['text' => $message->text]] : []),
                    ...array_map(fn (ToolCall $c) => ['functionCall' => array_filter([
                        'id' => $c->id,
                        'name' => $c->name,
                        'args' => (object) $c->arguments,
                    ])], $message->response?->toolCalls ?? []),
                ],
            ],

            'tool' => [
                'role' => 'user',
                'parts' => array_map(fn (array $r) => ['functionResponse' => array_filter([
                    'id' => $r['call']->id,
                    'name' => $r['call']->name,
                    'response' => (object) $r['result'],
                ])], $message->toolResults),
            ],
        };
    }

    /**
     * @param  array{name: string, description: string, parameters: array<string, mixed>}  $tool
     * @return array<string, mixed>
     */
    private function toDeclaration(array $tool): array
    {
        $declaration = ['name' => $tool['name'], 'description' => $tool['description']];

        // Gemini rejects an object schema with no properties: omit it instead.
        if (! empty($tool['parameters']['properties'])) {
            $declaration['parameters'] = $tool['parameters'];
        }

        return $declaration;
    }

    /**
     * @param  array<string, mixed>  $body
     */
    private function parse(array $body): LlmResponse
    {
        if ($reason = data_get($body, 'promptFeedback.blockReason')) {
            throw new LlmException("Gemini blocked the prompt ({$reason}).");
        }

        $content = data_get($body, 'candidates.0.content');
        if (! is_array($content)) {
            $finish = data_get($body, 'candidates.0.finishReason', 'unknown');
            throw new LlmException("Gemini returned no content (finishReason: {$finish}).");
        }

        $text = [];
        $calls = [];
        foreach ($content['parts'] ?? [] as $part) {
            if (isset($part['functionCall']['name'])) {
                $args = $part['functionCall']['args'] ?? [];
                $calls[] = new ToolCall(
                    name: (string) $part['functionCall']['name'],
                    arguments: is_array($args) ? $args : [],
                    id: $part['functionCall']['id'] ?? null,
                );
            } elseif (isset($part['text']) && empty($part['thought'])) {
                $text[] = $part['text'];
            }
        }

        $content['role'] ??= 'model';

        // json() decodes `"args": {}` to [], which would be re-sent as `"args": []`
        // and rejected by Gemini ("cannot start list"). Keep args a JSON object.
        foreach ($content['parts'] ?? [] as $i => $part) {
            if (isset($part['functionCall'])) {
                $content['parts'][$i]['functionCall']['args'] = (object) ($part['functionCall']['args'] ?? []);
            }
        }

        return new LlmResponse(
            text: $text === [] ? null : trim(implode('', $text)),
            toolCalls: $calls,
            raw: $content,
            model: $this->model,
        );
    }

    private function errorMessage(Response $response): string
    {
        $status = $response->status();
        $detail = data_get($response->json(), 'error.message');

        return match (true) {
            $status === 400 => 'Gemini rejected the request: '.($detail ?? 'bad request'),
            in_array($status, [401, 403], true) => 'Gemini rejected the API key (check LLM_API_KEY).',
            // e.g. "This model ... is no longer available to new users. Please use ..."
            $status === 404 => 'Gemini model not found (check LLM_MODEL)'.($detail ? ": {$detail}" : '.'),
            $status === 429 => 'Gemini quota or rate limit exceeded.',
            default => "Gemini error {$status} ({$this->model})".($detail ? ": {$detail}" : '.'),
        };
    }
}
