<?php

namespace Tests\Unit\Agent;

use App\Providers\AppServiceProvider;
use App\Services\Agent\Llm\FallbackLlmClient;
use App\Services\Agent\Llm\LlmClient;
use App\Services\Agent\Llm\LlmException;
use App\Services\Agent\Llm\LlmResponse;
use App\Services\Agent\Llm\Message;
use Illuminate\Support\Facades\Log;
use Tests\Support\FakeLlmClient;
use Tests\TestCase;

class FallbackLlmClientTest extends TestCase
{
    private FakeLlmClient $primary;

    private FakeLlmClient $second;

    private FakeLlmClient $third;

    private FallbackLlmClient $chain;

    protected function setUp(): void
    {
        parent::setUp();
        $this->primary = new FakeLlmClient('primary-model');
        $this->second = new FakeLlmClient('second-model');
        $this->third = new FakeLlmClient('third-model');
        $this->chain = new FallbackLlmClient([
            'primary-model' => $this->primary,
            'second-model' => $this->second,
            'third-model' => $this->third,
        ]);
    }

    private function generate(): LlmResponse
    {
        return $this->chain->generate('system', [Message::user('q')], [['name' => 't', 'description' => 'd', 'parameters' => []]]);
    }

    public function test_primary_answers_and_fallbacks_are_not_called(): void
    {
        Log::spy();
        $this->primary->thenAnswer('hi');

        $response = $this->generate();

        $this->assertSame('hi', $response->text);
        $this->assertSame('primary-model', $response->model);
        $this->assertSame([], $this->second->requests);
        Log::shouldHaveReceived('info')->with('llm.model_answered', ['model' => 'primary-model', 'fallback' => false])->once();
    }

    public function test_503_or_timeout_moves_to_the_next_model_with_the_same_request(): void
    {
        Log::spy();
        $this->primary->thenUnavailable('Gemini error 503 (primary-model): high demand');
        $this->second->thenUnavailable('Could not reach Gemini (second-model): cURL error 28: timed out');
        $this->third->thenAnswer('from third');

        $response = $this->generate();

        $this->assertSame('from third', $response->text);
        $this->assertSame('third-model', $response->model);
        $this->assertEquals($this->primary->requests, $this->third->requests, 'same system/messages/tools');

        Log::shouldHaveReceived('warning')->with('llm.model_unavailable', \Mockery::on(fn ($c) => $c['model'] === 'primary-model'))->once();
        Log::shouldHaveReceived('warning')->with('llm.model_unavailable', \Mockery::on(fn ($c) => $c['model'] === 'second-model'))->once();
        Log::shouldHaveReceived('info')->with('llm.model_answered', ['model' => 'third-model', 'fallback' => true])->once();
    }

    public function test_other_errors_are_thrown_without_trying_other_models(): void
    {
        $this->primary->thenFail('Gemini rejected the API key (check LLM_API_KEY).');

        try {
            $this->generate();
            $this->fail('Expected LlmException');
        } catch (LlmException $e) {
            $this->assertSame('Gemini rejected the API key (check LLM_API_KEY).', $e->getMessage());
        }
        $this->assertSame([], $this->second->requests);
    }

    public function test_all_models_unavailable_throws_with_the_chain_and_last_error(): void
    {
        $this->primary->thenUnavailable();
        $this->second->thenUnavailable();
        $this->third->thenUnavailable('Gemini error 503 (third-model): high demand');

        try {
            $this->generate();
            $this->fail('Expected LlmException');
        } catch (LlmException $e) {
            $this->assertTrue($e->modelUnavailable);
            $this->assertStringContainsString('primary-model, second-model, third-model', $e->getMessage());
            $this->assertStringContainsString('third-model): high demand', $e->getMessage());
        }
    }

    public function test_a_failed_model_is_skipped_for_the_rest_of_the_question(): void
    {
        $this->primary->thenUnavailable();
        $this->second->thenCallTool('get_employee_stats')->thenAnswer('done');

        $this->assertSame('second-model', $this->generate()->model);
        $this->assertSame('second-model', $this->generate()->model);

        $this->assertCount(1, $this->primary->requests, 'primary not retried on the 2nd call');
        $this->assertCount(2, $this->second->requests);
    }

    public function test_model_chain_parsing(): void
    {
        $this->assertSame(['a'], AppServiceProvider::modelChain('a', ''));
        $this->assertSame(['a', 'b', 'c'], AppServiceProvider::modelChain('a', ' b, ,a,c ,b'));
        $this->assertSame(['a', 'b'], AppServiceProvider::modelChain(' a ', ['b']));
    }

    public function test_container_builds_the_chain_from_config_in_order(): void
    {
        config([
            'llm.model' => 'gemini-3.5-flash-lite',
            'llm.fallback_models' => 'gemini-3.1-flash-lite, gemini-flash-lite-latest',
        ]);

        $this->assertSame(
            ['gemini-3.5-flash-lite', 'gemini-3.1-flash-lite', 'gemini-flash-lite-latest'],
            app(LlmClient::class)->models(),
        );
        $this->assertNotSame(app(LlmClient::class), app(LlmClient::class), 'fresh chain per resolve');
    }
}
