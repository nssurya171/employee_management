<?php

namespace Tests\Support;

use App\Services\Agent\Llm\LlmClient;
use App\Services\Agent\Llm\LlmException;
use App\Services\Agent\Llm\LlmResponse;
use App\Services\Agent\Llm\Message;
use App\Services\Agent\Llm\ToolCall;
use PHPUnit\Framework\Assert;

/**
 * Scripted LLM for tests: returns queued responses in order and records
 * every request. Never makes a network call.
 */
class FakeLlmClient implements LlmClient
{
    /** @var list<LlmResponse|LlmException> */
    private array $queue = [];

    /** @var list<array{system: string, messages: list<Message>, tools: list<array<string, mixed>>}> */
    public array $requests = [];

    /** Reported as LlmResponse::$model, like a real client. */
    public function __construct(public readonly string $model = 'fake-model') {}

    /**
     * @param  array<string, mixed>  $arguments
     */
    public function thenCallTool(string $name, array $arguments = []): static
    {
        return $this->thenCallTools([new ToolCall($name, $arguments, 'call-'.(count($this->queue) + 1))]);
    }

    /**
     * @param  list<ToolCall>  $calls
     */
    public function thenCallTools(array $calls): static
    {
        $this->queue[] = new LlmResponse(toolCalls: $calls);

        return $this;
    }

    public function thenAnswer(string $text): static
    {
        $this->queue[] = new LlmResponse(text: $text);

        return $this;
    }

    public function thenFail(string $message = 'Gemini quota or rate limit exceeded.'): static
    {
        $this->queue[] = new LlmException($message);

        return $this;
    }

    /** Like a 503 / timeout: FallbackLlmClient should move to the next model. */
    public function thenUnavailable(string $message = 'Gemini error 503: high demand'): static
    {
        $this->queue[] = new LlmException($message, modelUnavailable: true);

        return $this;
    }

    public function generate(string $system, array $messages, array $tools): LlmResponse
    {
        $this->requests[] = compact('system', 'messages', 'tools');

        $next = array_shift($this->queue);
        Assert::assertNotNull($next, 'FakeLlmClient: no more scripted responses.');

        if ($next instanceof LlmException) {
            throw $next;
        }

        return new LlmResponse(text: $next->text, toolCalls: $next->toolCalls, raw: $next->raw, model: $this->model);
    }

    /**
     * Tool results the agent sent back on the given request (1-based).
     *
     * @return list<array<string, mixed>>
     */
    public function toolResultsSentOn(int $request): array
    {
        $last = end($this->requests[$request - 1]['messages']);

        return array_map(fn ($r) => $r['result'], $last->toolResults);
    }
}
