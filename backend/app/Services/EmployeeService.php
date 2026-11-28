<?php

namespace App\Services;

use App\Models\Employee;
use Illuminate\Database\Eloquent\Collection;

/**
 * All employee reads go through here: the REST API and the AI agent's tools
 * both use it, so they always apply the same filters and the same 5-year rule.
 */
class EmployeeService
{
    /**
     * @param  array{active?: bool, highlighted?: bool, department?: string, min_years?: int}  $filters
     * @return Collection<int, Employee>
     */
    public function list(array $filters = []): Collection
    {
        return Employee::query()
            ->when(isset($filters['active']), fn ($q) => $q->active($filters['active']))
            ->when(isset($filters['highlighted']), fn ($q) => $q->highlighted($filters['highlighted']))
            ->when(isset($filters['department']), fn ($q) => $q->inDepartment($filters['department']))
            ->when(isset($filters['min_years']), fn ($q) => $q->minYears($filters['min_years']))
            ->orderBy('name')
            ->get();
    }

    /**
     * @return list<string>
     */
    public function departments(): array
    {
        return Employee::query()->distinct()->orderBy('department')->pluck('department')->all();
    }

    /**
     * Headline numbers. Computed from the models so they use exactly the same
     * isHighlighted() / yearsOfService() as the API responses.
     *
     * @return array{total: int, active: int, inactive: int, highlighted: int,
     *     average_years_of_service: float, by_department: array<string, array{total: int, active: int, highlighted: int}>}
     */
    public function stats(): array
    {
        $all = Employee::query()->get();

        $summarise = fn (Collection $group) => [
            'total' => $group->count(),
            'active' => $group->where('is_active', true)->count(),
            'highlighted' => $group->filter(fn (Employee $e) => $e->isHighlighted())->count(),
        ];

        return [
            ...$summarise($all),
            'inactive' => $all->where('is_active', false)->count(),
            'average_years_of_service' => round((float) $all->avg(fn (Employee $e) => $e->yearsOfService()), 1),
            'by_department' => $all->groupBy('department')->sortKeys()->map($summarise)->all(),
        ];
    }
}
