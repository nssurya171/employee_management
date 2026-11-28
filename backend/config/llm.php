<?php

/*
| LLM settings for the AI agent (app/Services/Agent).
| Secrets live in .env only. The Flutter app never sees any of this.
*/

return [
    // Which LlmClient implementation to bind. Supported: "gemini".
    'provider' => env('LLM_PROVIDER', 'gemini'),

    'model' => env('LLM_MODEL', 'gemini-3.8-flash'),

    // Comma-separated models to try, in order, when LLM_MODEL is overloaded
    // (503) or times out. Empty = no fallback. e.g. "gemini-3.1-flash-lite,gemini-flash-lite-latest"
    'fallback_models' => env('LLM_FALLBACK_MODELS', ''),

    'api_key' => env('LLM_API_KEY'),

    'gemini' => [
        'base_url' => env('LLM_GEMINI_BASE_URL', 'https://generativelanguage.googleapis.com/v1beta'),
    ],

    // Seconds. Per HTTP call to the LLM provider.
    'timeout' => (int) env('LLM_TIMEOUT', 20),
    'connect_timeout' => (int) env('LLM_CONNECT_TIMEOUT', 5),

    // Seconds. Stop starting new LLM calls after this, so one question can't
    // run for minutes. Keep it below the app's HTTP timeout (Flutter: 60s).
    'total_timeout' => (int) env('LLM_TOTAL_TIMEOUT', 45),

    // LLM round trips per question. Hard-capped at 5 in AgentService.
    'max_iterations' => (int) env('LLM_MAX_ITERATIONS', 5),

    // POST /api/agent/ask requests per minute, per IP.
    'rate_limit_per_minute' => (int) env('LLM_RATE_LIMIT_PER_MINUTE', 10),
];
