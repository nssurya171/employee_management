<?php

namespace App\Services\Agent\Tools;

use App\Models\Employee;
use App\Services\EmployeeService;
use Illuminate\Validation\ValidationException;

class SearchEmployeesTool implements Tool
{
    /** Keep the LLM prompt small; the app still gets every match. */
    private const MAX_ROWS_FOR_LLM = 50;

    public function __construct(private readonly EmployeeService $employees) {}

    public function name(): string
    {
        return 'search_employees';
    }

    public function description(): string
    {
        return 'Search employees. All filters are optional and combined with AND. '
            .'Returns the matching employees with their years of service and whether they are highlighted. '
            .'"highlighted" means active AND strictly more than 5 years of service (the company rule). '
            .'Use highlighted=true for questions like "more than 5 years and active".';
    }

    public function parameters(): array
    {
        return [
            'type' => 'object',
            'properties' => [
                'department' => [
                    'type' => 'string',
                    'description' => 'Exact department name, e.g. "Sales".',
                ],
                'active' => [
                    'type' => 'boolean',
                    'description' => 'true = only active employees, false = only inactive.',
                ],
                'highlighted' => [
                    'type' => 'boolean',
                    'description' => 'true = active AND more than 5 years of service. false = everyone else.',
                ],
                'min_years' => [
                    'type' => 'integer',
                    'description' => 'At least this many FULL years of service (inclusive). min_years=5 includes people at exactly 5 years.',
                ],
            ],
        ];
    }

    public function rules(): array
    {
        return [
            'department' => ['sometimes', 'string', 'max:100'],
            'active' => ['sometimes', 'boolean'],
            'highlighted' => ['sometimes', 'boolean'],
            'min_years' => ['sometimes', 'integer', 'min:0', 'max:60'],
        ];
    }

    public function execute(array $arguments): ToolResult
    {
        $filters = [];

        if (isset($arguments['department'])) {
            $filters['department'] = $this->canonicalDepartment($arguments['department']);
        }
        foreach (['active', 'highlighted'] as $key) {
            if (isset($arguments[$key])) {
                $filters[$key] = filter_var($arguments[$key], FILTER_VALIDATE_BOOL);
            }
        }
        if (isset($arguments['min_years'])) {
            $filters['min_years'] = (int) $arguments['min_years'];
        }

        $matches = $this->employees->list($filters);

        return new ToolResult(
            data: [
                'filters_applied' => (object) $filters,
                'count' => $matches->count(),
                'truncated' => $matches->count() > self::MAX_ROWS_FOR_LLM,
                'employees' => $matches->take(self::MAX_ROWS_FOR_LLM)->map(fn (Employee $e) => [
                    'id' => $e->id,
                    'name' => $e->name,
                    'designation' => $e->designation,
                    'department' => $e->department,
                    'joining_date' => $e->joining_date->toDateString(),
                    'years_of_service' => $e->yearsOfService(),
                    'is_active' => $e->is_active,
                    'is_highlighted' => $e->isHighlighted(),
                ])->values()->all(),
            ],
            employees: $matches,
        );
    }

    /**
     * "sales" -> "Sales". Unknown names fail with the valid list, so the LLM can correct itself.
     */
    private function canonicalDepartment(string $department): string
    {
        $known = $this->employees->departments();

        foreach ($known as $name) {
            if (strcasecmp($name, trim($department)) === 0) {
                return $name;
            }
        }

        throw ValidationException::withMessages([
            'department' => 'Unknown department "'.$department.'". Valid: '.implode(', ', $known).'.',
        ]);
    }
}
