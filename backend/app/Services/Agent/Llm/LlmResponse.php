<?php

namespace App\Services\Agent\Llm;

final readonly class LlmResponse
{
    /**
     * @param  list<ToolCall>  $toolCalls
     * @param  array<string, mixed>|null  $raw  Provider-specific message, sent back
     *                                          as-is on the next turn (e.g. Gemini thought signatures).
     * @param  string|null  $model  The model that produced this response.
     */
    public function __construct(
        public ?string $text = null,
        public array $toolCalls = [],
        public ?array $raw = null,
        public ?string $model = null,
    ) {}

    public function wantsTools(): bool
    {
        return $this->toolCalls !== [];
    }
}
