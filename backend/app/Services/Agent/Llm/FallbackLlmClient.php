<?php

namespace App\Services\Agent\Llm;

use Illuminate\Support\Facades\Log;
use InvalidArgumentException;

/**
 * Tries models in order (LLM_MODEL, then LLM_FALLBACK_MODELS). Moves to the
 * next model only when the current one is unavailable (503 / timeout); any
 * other error is thrown straight away, since another model would fail too.
 *
 * Sticky per instance (one instance per request): once a model has failed,
 * later calls for the same question skip it instead of waiting on it again.
 * This also keeps one conversation on one model as much as possible, which
 * matters for Gemini's model-specific thought signatures.
 */
class FallbackLlmClient implements LlmClient
{
    /** @var array<string, LlmClient> model name => client, in order of preference */
    private array $clients;

    /** @var array<string, true> */
    private array $unavailable = [];

    /**
     * @param  array<string, LlmClient>  $clients
     */
    public function __construct(array $clients)
    {
        if ($clients === []) {
            throw new InvalidArgumentException('FallbackLlmClient needs at least one model.');
        }
        $this->clients = $clients;
    }

    /**
     * @return list<string>
     */
    public function models(): array
    {
        return array_keys($this->clients);
    }

    public function generate(string $system, array $messages, array $tools): LlmResponse
    {
        $primary = array_key_first($this->clients);
        $lastError = null;

        foreach ($this->clients as $model => $client) {
            if (isset($this->unavailable[$model])) {
                continue;
            }

            try {
                $response = $client->generate($system, $messages, $tools);
            } catch (LlmException $e) {
                if (! $e->modelUnavailable) {
                    throw $e;
                }
                Log::warning('llm.model_unavailable', ['model' => $model, 'error' => $e->getMessage()]);
                $this->unavailable[$model] = true;
                $lastError = $e;

                continue;
            }

            Log::info('llm.model_answered', ['model' => $model, 'fallback' => $model !== $primary]);

            return $response->model === $model ? $response : new LlmResponse(
                text: $response->text,
                toolCalls: $response->toolCalls,
                raw: $response->raw,
                model: $model,
            );
        }

        throw new LlmException(
            'All models are unavailable ('.implode(', ', $this->models()).'). Last error: '
                .($lastError?->getMessage() ?? 'none tried'),
            modelUnavailable: true,
            previous: $lastError,
        );
    }
}
