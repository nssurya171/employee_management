<?php

namespace App\Services;

use App\Models\Employee;
use Illuminate\Database\Eloquent\Collection;

class EmployeeService
{
    /**
     * @param  array{active?: bool, highlighted?: bool, department?: string}  $filters
     * @return Collection<int, Employee>
     */
    public function list(array $filters = []): Collection
    {
        return Employee::query()
            ->when(isset($filters['active']), fn ($q) => $q->active($filters['active']))
            ->when(isset($filters['highlighted']), fn ($q) => $q->highlighted($filters['highlighted']))
            ->when(isset($filters['department']), fn ($q) => $q->inDepartment($filters['department']))
            ->orderBy('name')
            ->get();
    }
}
