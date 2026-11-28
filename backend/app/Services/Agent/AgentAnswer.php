<?php

namespace App\Services\Agent;

use App\Models\Employee;
use Illuminate\Support\Collection;

final readonly class AgentAnswer
{
    /**
     * @param  Collection<int, Employee>  $employees
     * @param  list<array{name: string, arguments: array<string, mixed>, ok: bool, result_count?: int, error?: string}>  $toolCalls
     */
    public function __construct(
        public string $answer,
        public Collection $employees,
        public array $toolCalls,
        public int $iterations,
        /** The model that produced the final answer (may be a fallback). */
        public ?string $model = null,
    ) {}
}
