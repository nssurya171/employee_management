<?php

namespace App\Services\Agent\Tools;

use App\Models\Employee;
use Illuminate\Support\Collection;

final readonly class ToolResult
{
    /**
     * @param  array<string, mixed>  $data  What the LLM sees.
     * @param  Collection<int, Employee>|null  $employees  Matching employees, if any (shown in the app).
     */
    public function __construct(
        public array $data,
        public ?Collection $employees = null,
    ) {}
}
