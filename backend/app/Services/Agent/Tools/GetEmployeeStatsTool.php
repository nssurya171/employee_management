<?php

namespace App\Services\Agent\Tools;

use App\Services\EmployeeService;

class GetEmployeeStatsTool implements Tool
{
    public function __construct(private readonly EmployeeService $employees) {}

    public function name(): string
    {
        return 'get_employee_stats';
    }

    public function description(): string
    {
        return 'Headline numbers: total, active, inactive, highlighted (active AND more than 5 years), '
            .'average years of service, and the same counts per department. Takes no arguments.';
    }

    public function parameters(): array
    {
        return ['type' => 'object', 'properties' => []];
    }

    public function rules(): array
    {
        return [];
    }

    public function execute(array $arguments): ToolResult
    {
        return new ToolResult(data: $this->employees->stats());
    }
}
