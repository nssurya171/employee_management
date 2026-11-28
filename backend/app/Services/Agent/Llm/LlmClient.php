<?php

namespace App\Services\Agent\Llm;

/**
 * Provider-agnostic chat-with-tools client. AgentService only talks to this,
 * so swapping Gemini for another provider means one new class.
 */
interface LlmClient
{
    /**
     * @param  string  $system  System instructions.
     * @param  list<Message>  $messages  Conversation so far.
     * @param  list<array{name: string, description: string, parameters: array<string, mixed>}>  $tools
     *
     * @throws LlmException on network, auth, quota or malformed-response errors.
     */
    public function generate(string $system, array $messages, array $tools): LlmResponse;
}
