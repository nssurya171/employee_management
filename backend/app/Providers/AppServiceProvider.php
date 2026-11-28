<?php

namespace App\Providers;

use App\Services\Agent\AgentService;
use App\Services\Agent\Llm\FallbackLlmClient;
use App\Services\Agent\Llm\GeminiClient;
use App\Services\Agent\Llm\LlmClient;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Client\Factory as HttpFactory;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use InvalidArgumentException;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        // Not a singleton: a new chain per request, so "skip a failed model"
        // only lasts for one question.
        $this->app->bind(LlmClient::class, function ($app) {
            $config = $app['config']['llm'];

            $clients = [];
            foreach (self::modelChain($config['model'], $config['fallback_models'] ?? '') as $model) {
                $clients[$model] = match ($config['provider']) {
                    'gemini' => new GeminiClient(
                        http: $app->make(HttpFactory::class),
                        apiKey: $config['api_key'],
                        model: $model,
                        baseUrl: $config['gemini']['base_url'],
                        timeout: $config['timeout'],
                        connectTimeout: $config['connect_timeout'],
                    ),
                    default => throw new InvalidArgumentException("Unsupported LLM_PROVIDER \"{$config['provider']}\"."),
                };
            }

            return new FallbackLlmClient($clients);
        });

        $this->app->when(AgentService::class)->needs('$maxIterations')->giveConfig('llm.max_iterations');
        $this->app->when(AgentService::class)->needs('$totalTimeoutSeconds')->giveConfig('llm.total_timeout');
    }

    /**
     * "a" + " b, ,a,c " -> [a, b, c]: trimmed, no blanks, no duplicates, primary first.
     *
     * @param  string|list<string>  $fallbacks  LLM_FALLBACK_MODELS (comma-separated) or a list
     * @return list<string>
     */
    public static function modelChain(string $primary, string|array $fallbacks): array
    {
        $list = is_array($fallbacks) ? $fallbacks : explode(',', $fallbacks);

        return array_values(array_unique(array_filter(
            array_map('trim', [$primary, ...$list]),
            fn (string $m) => $m !== '',
        )));
    }

    public function boot(): void
    {
        RateLimiter::for('agent', fn (Request $request) => Limit::perMinute(
            max(1, (int) config('llm.rate_limit_per_minute', 10))
        )->by($request->ip()));
    }
}
