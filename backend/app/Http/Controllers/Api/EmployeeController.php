<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\ListEmployeesRequest;
use App\Http\Resources\EmployeeResource;
use App\Models\Employee;
use App\Services\EmployeeService;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class EmployeeController extends Controller
{
    public function __construct(private readonly EmployeeService $employees) {}

    public function index(ListEmployeesRequest $request): AnonymousResourceCollection
    {
        $filters = $request->filters();
        $employees = $this->employees->list($filters);

        return EmployeeResource::collection($employees)->additional([
            'meta' => [
                'total' => $employees->count(),
                'filters' => (object) $filters,
                'as_of' => today()->toDateString(),
            ],
        ]);
    }

    public function show(Employee $employee): EmployeeResource
    {
        return (new EmployeeResource($employee))->additional([
            'meta' => ['as_of' => today()->toDateString()],
        ]);
    }
}
