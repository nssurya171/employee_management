<?php

namespace App\Services\Agent\Llm;

use RuntimeException;
use Throwable;

/**
 * Anything that went wrong talking to the LLM provider.
 * The message is safe to log: it never contains the API key.
 */
class LlmException extends RuntimeException
{
    /**
     * @param  bool  $modelUnavailable  The model is overloaded (503) or did not answer in
     *                                  time. Another model may work, so FallbackLlmClient
     *                                  tries the next one. Other errors (bad key, bad
     *                                  request, quota) would fail on every model.
     */
    public function __construct(
        string $message,
        public readonly bool $modelUnavailable = false,
        ?Throwable $previous = null,
    ) {
        parent::__construct($message, 0, $previous);
    }
}
