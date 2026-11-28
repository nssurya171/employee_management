<?php

namespace Tests\Unit\Agent;

use App\Services\Agent\Llm\FallbackLlmClient;
use App\Services\Agent\Llm\GeminiClient;
use App\Services\Agent\Llm\LlmClient;
use App\Services\Agent\Llm\LlmException;
use App\Services\Agent\Llm\LlmResponse;
use App\Services\Agent\Llm\Message;
use App\Services\Agent\Llm\ToolCall;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/**
 * Request/response mapping for Gemini, against Http::fake (no network).
 */
class GeminiClientTest extends TestCase
{
    private const URL = 'https://generativelanguage.googleapis.com/v1beta/models/test-model:generateContent';

    private array $tools = [
        ['name' => 'search_employees', 'description' => 'Search', 'parameters' => [
            'type' => 'object', 'properties' => ['department' => ['type' => 'string']],
        ]],
        ['name' => 'get_employee_stats', 'description' => 'Stats', 'parameters' => [
            'type' => 'object', 'properties' => [],
        ]],
    ];

    private function client(?string $key = 'test-fake-key'): GeminiClient
    {
        return new GeminiClient(Http::getFacadeRoot(), $key, 'test-model',
            'https://generativelanguage.googleapis.com/v1beta', timeout: 20, connectTimeout: 5, retryDelaysMs: [0, 0]);
    }

    public function test_container_builds_the_model_chain_from_config_with_the_test_key(): void
    {
        $client = app(LlmClient::class);
        $this->assertInstanceOf(FallbackLlmClient::class, $client);
        // phpunit.xml sets no fallbacks, so tests don't depend on your .env.
        $this->assertSame(['test-model'], $client->models());
        // phpunit.xml overrides .env, so the real key is never used in tests.
        $this->assertSame('test-fake-key', config('llm.api_key'));
    }

    public function test_sends_key_in_header_not_url_and_maps_tools(): void
    {
        Http::fake([self::URL => Http::response(['candidates' => [[
            'content' => ['role' => 'model', 'parts' => [['text' => 'Hi']]],
        ]]])]);

        $response = $this->client()->generate('be nice', [Message::user('hello')], $this->tools);

        $this->assertSame('Hi', $response->text);
        Http::assertSent(function (Request $request) {
            $body = $request->data();

            return $request->url() === self::URL
                && ! str_contains($request->url(), 'test-fake-key')
                && $request->header('x-goog-api-key') === ['test-fake-key']
                && $body['systemInstruction']['parts'][0]['text'] === 'be nice'
                && $body['contents'] === [['role' => 'user', 'parts' => [['text' => 'hello']]]]
                && $body['tools'][0]['functionDeclarations'][0]['name'] === 'search_employees'
                && isset($body['tools'][0]['functionDeclarations'][0]['parameters'])
                // No-arg tool: parameters omitted (Gemini rejects empty object schemas)
                && ! isset($body['tools'][0]['functionDeclarations'][1]['parameters']);
        });
    }

    public function test_parses_function_calls_and_skips_thought_text(): void
    {
        $content = ['role' => 'model', 'parts' => [
            ['text' => 'thinking...', 'thought' => true],
            ['functionCall' => ['name' => 'search_employees', 'args' => ['department' => 'Sales']],
                'thoughtSignature' => 'sig-123'],
        ]];
        Http::fake([self::URL => Http::response(['candidates' => [['content' => $content]]])]);

        $response = $this->client()->generate('s', [Message::user('q')], $this->tools);

        $this->assertNull($response->text);
        $this->assertEquals([new ToolCall('search_employees', ['department' => 'Sales'])], $response->toolCalls);
        // Compare as JSON: that is what gets sent back to Gemini.
        $this->assertSame(json_encode($content), json_encode($response->raw));
    }

    /**
     * Regression: a no-argument call comes back as `"args": {}`. PHP decodes it
     * to [], and echoing that as `"args": []` made Gemini reject the next request
     * with "Proto field is not repeating, cannot start list".
     */
    public function test_no_argument_function_call_is_echoed_with_args_as_an_object(): void
    {
        $toolTurn = '{"candidates":[{"content":{"role":"model","parts":[{"functionCall":'
            .'{"name":"get_employee_stats","args":{}},"thoughtSignature":"sig-1"}]}}]}';
        Http::fake([self::URL => Http::sequence()
            ->push($toolTurn, 200, ['Content-Type' => 'application/json'])
            ->push(['candidates' => [['content' => ['role' => 'model', 'parts' => [['text' => 'There are 20.']]]]]])]);

        $client = $this->client();
        $first = $client->generate('s', [Message::user('How many?')], $this->tools);
        $call = $first->toolCalls[0];
        $this->assertSame([], $call->arguments);

        $second = $client->generate('s', [
            Message::user('How many?'),
            Message::assistant($first),
            Message::toolResults([['call' => $call, 'result' => ['total' => 20]]]),
        ], $this->tools);

        $this->assertSame('There are 20.', $second->text);
        $body = Http::recorded()[1][0]->body();
        $this->assertStringContainsString('"functionCall":{"name":"get_employee_stats","args":{}}', $body);
        $this->assertStringNotContainsString('"args":[]', $body);
        $this->assertStringContainsString('"thoughtSignature":"sig-1"', $body);
    }

    public function test_echoes_model_content_and_sends_function_responses(): void
    {
        Http::fake([self::URL => Http::response(['candidates' => [[
            'content' => ['role' => 'model', 'parts' => [['text' => 'Done']]],
        ]]])]);

        $raw = ['role' => 'model', 'parts' => [[
            'functionCall' => ['name' => 'get_employee_stats', 'args' => []], 'thoughtSignature' => 'sig-123',
        ]]];
        $call = new ToolCall('get_employee_stats');

        $this->client()->generate('s', [
            Message::user('how many?'),
            Message::assistant(new LlmResponse(toolCalls: [$call], raw: $raw)),
            Message::toolResults([['call' => $call, 'result' => ['total' => 20]]]),
        ], $this->tools);

        Http::assertSent(function (Request $request) use ($raw) {
            $contents = json_decode($request->body(), true)['contents'];

            return $contents[1] === $raw // unchanged, thoughtSignature kept
                && $contents[2] === ['role' => 'user', 'parts' => [[
                    'functionResponse' => ['name' => 'get_employee_stats', 'response' => ['total' => 20]],
                ]]];
        });
    }

    public function test_missing_key_fails_without_a_request(): void
    {
        $this->expectException(LlmException::class);
        $this->expectExceptionMessage('LLM_API_KEY is not configured.');

        try {
            $this->client(key: '')->generate('s', [Message::user('q')], []);
        } finally {
            Http::assertNothingSent();
        }
    }

    public static function errorCases(): array
    {
        return [
            'bad key' => [403, 'Gemini rejected the API key (check LLM_API_KEY).'],
            'quota' => [429, 'Gemini quota or rate limit exceeded.'],
            'unknown model' => [404, 'Gemini model not found (check LLM_MODEL): boom'],
            'server' => [500, 'Gemini error 500 (test-model): boom'],
        ];
    }

    #[DataProvider('errorCases')]
    public function test_http_errors_become_llm_exceptions_without_the_key(int $status, string $message): void
    {
        Http::fake([self::URL => Http::response(['error' => ['message' => 'boom']], $status)]);

        try {
            $this->client()->generate('s', [Message::user('q')], []);
            $this->fail('Expected LlmException');
        } catch (LlmException $e) {
            $this->assertSame($message, $e->getMessage());
            $this->assertStringNotContainsString('test-fake-key', $e->getMessage());
        }
    }

    public function test_retries_overloaded_503_then_succeeds(): void
    {
        Http::fake([self::URL => Http::sequence()
            ->push(['error' => ['message' => 'high demand']], 503)
            ->push(['error' => ['message' => 'high demand']], 503)
            ->push(['candidates' => [['content' => ['role' => 'model', 'parts' => [['text' => 'OK']]]]]])]);

        $this->assertSame('OK', $this->client()->generate('s', [Message::user('q')], [])->text);
        Http::assertSentCount(3);
    }

    public function test_gives_up_after_two_retries(): void
    {
        Http::fake([self::URL => Http::response(['error' => ['message' => 'high demand']], 503)]);

        try {
            $this->client()->generate('s', [Message::user('q')], []);
            $this->fail('Expected LlmException');
        } catch (LlmException $e) {
            $this->assertSame('Gemini error 503 (test-model): high demand', $e->getMessage());
            $this->assertTrue($e->modelUnavailable, '503 -> try the next model');
        }
        Http::assertSentCount(3);
    }

    public function test_quota_429_is_not_retried(): void
    {
        Http::fake([self::URL => Http::response([], 429)]);

        try {
            $this->client()->generate('s', [Message::user('q')], []);
        } catch (LlmException) {
        }
        Http::assertSentCount(1);
    }

    public function test_connection_failure_or_timeout_marks_the_model_unavailable(): void
    {
        Http::fake([self::URL => Http::failedConnection('cURL error 28: Operation timed out')]);

        try {
            $this->client()->generate('s', [Message::user('q')], []);
            $this->fail('Expected LlmException');
        } catch (LlmException $e) {
            $this->assertTrue($e->modelUnavailable);
            $this->assertStringContainsString('(test-model)', $e->getMessage());
        }
    }

    public static function notUnavailableCases(): array
    {
        return ['bad request' => [400], 'bad key' => [403], 'unknown model' => [404], 'quota' => [429], 'server' => [500]];
    }

    #[DataProvider('notUnavailableCases')]
    public function test_other_errors_do_not_trigger_a_fallback(int $status): void
    {
        Http::fake([self::URL => Http::response(['error' => ['message' => 'x']], $status)]);

        try {
            $this->client()->generate('s', [Message::user('q')], []);
            $this->fail('Expected LlmException');
        } catch (LlmException $e) {
            $this->assertFalse($e->modelUnavailable);
        }
    }

    public function test_responses_report_the_model(): void
    {
        Http::fake([self::URL => Http::response(['candidates' => [[
            'content' => ['role' => 'model', 'parts' => [['text' => 'Hi']]],
        ]]])]);

        $this->assertSame('test-model', $this->client()->generate('s', [Message::user('q')], [])->model);
    }

    public function test_blocked_or_empty_responses_become_llm_exceptions(): void
    {
        Http::fake([self::URL => Http::sequence()
            ->push(['promptFeedback' => ['blockReason' => 'SAFETY']])
            ->push(['candidates' => [['finishReason' => 'MAX_TOKENS']]])]);

        foreach (['blocked the prompt (SAFETY)', 'finishReason: MAX_TOKENS'] as $expected) {
            try {
                $this->client()->generate('s', [Message::user('q')], []);
                $this->fail('Expected LlmException');
            } catch (LlmException $e) {
                $this->assertStringContainsString($expected, $e->getMessage());
            }
        }
    }
}
