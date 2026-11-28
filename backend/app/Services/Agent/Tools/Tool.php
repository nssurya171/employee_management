<?php

namespace App\Services\Agent\Tools;

/**
 * A read-only function the LLM may call. Tools never create, update or delete.
 */
interface Tool
{
    public function name(): string;

    public function description(): string;

    /**
     * JSON schema of the arguments, as sent to the LLM.
     *
     * @return array{type: 'object', properties: array<string, mixed>}
     */
    public function parameters(): array;

    /**
     * Laravel validation rules for the arguments. Arguments not listed in
     * parameters() are rejected by AgentService before this runs.
     *
     * @return array<string, mixed>
     */
    public function rules(): array;

    /**
     * @param  array<string, mixed>  $arguments  Already validated.
     */
    public function execute(array $arguments): ToolResult;
}
