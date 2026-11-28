<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\AskAgentRequest;
use App\Http\Resources\EmployeeResource;
use App\Services\Agent\AgentService;
use App\Services\Agent\Llm\LlmException;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Log;

class AgentController extends Controller
{
    public function __construct(private readonly AgentService $agent) {}

    public function ask(AskAgentRequest $request): JsonResponse
    {
        try {
            $result = $this->agent->ask($request->validated('question'));
        } catch (LlmException $e) {
            // Details go to the log only; LlmException messages never contain the key.
            Log::error('agent.llm_failed', ['error' => $e->getMessage()]);

            return response()->json([
                'message' => 'The AI assistant is unavailable right now. Please try again later.',
            ], 503);
        }

        return response()->json([
            'answer' => $result->answer,
            'employees' => EmployeeResource::collection($result->employees)->resolve($request),
            'tool_calls' => $result->toolCalls,
            'model' => $result->model,
        ]);
    }
}
