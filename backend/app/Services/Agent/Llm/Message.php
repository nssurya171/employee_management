<?php

namespace App\Services\Agent\Llm;

/**
 * One turn of the conversation, in a provider-neutral form.
 */
final readonly class Message
{
    /**
     * @param  list<array{call: ToolCall, result: array<string, mixed>}>  $toolResults
     */
    private function __construct(
        public string $role,
        public ?string $text = null,
        public ?LlmResponse $response = null,
        public array $toolResults = [],
    ) {}

    public static function user(string $text): self
    {
        return new self('user', text: $text);
    }

    public static function assistant(LlmResponse $response): self
    {
        return new self('assistant', text: $response->text, response: $response);
    }

    /**
     * @param  list<array{call: ToolCall, result: array<string, mixed>}>  $results
     */
    public static function toolResults(array $results): self
    {
        return new self('tool', toolResults: $results);
    }
}
