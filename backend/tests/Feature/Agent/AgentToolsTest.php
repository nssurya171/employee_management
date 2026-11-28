<?php

namespace Tests\Feature\Agent;

use App\Models\Employee;
use App\Services\Agent\Tools\GetEmployeeStatsTool;
use App\Services\Agent\Tools\SearchEmployeesTool;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

class AgentToolsTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(Carbon::parse('2026-06-15 10:00:00'));

        // Same edge cases as the seeder / API tests.
        Employee::factory()->active()->joinedOn('2021-06-15')->create(['name' => 'Exactly Five', 'department' => 'Sales']);
        Employee::factory()->active()->joinedOn('2021-06-14')->create(['name' => 'Five Plus One', 'department' => 'Sales']);
        Employee::factory()->active()->joinedOn('2021-07-15')->create(['name' => 'Almost Five', 'department' => 'Engineering']);
        Employee::factory()->inactive()->joinedOn('2016-06-15')->create(['name' => 'Inactive Ten', 'department' => 'Sales']);
    }

    private function search(array $arguments): array
    {
        return app(SearchEmployeesTool::class)->execute($arguments)->data;
    }

    private function names(array $data): array
    {
        return array_column($data['employees'], 'name');
    }

    public function test_highlighted_uses_the_strict_five_year_rule(): void
    {
        $data = $this->search(['department' => 'Sales', 'highlighted' => true]);

        $this->assertSame(['Five Plus One'], $this->names($data));
        $this->assertSame(1, $data['count']);
        $this->assertTrue($data['employees'][0]['is_highlighted']);
    }

    public function test_min_years_is_inclusive_full_years(): void
    {
        $this->assertSame(
            ['Exactly Five', 'Five Plus One', 'Inactive Ten'],
            $this->names($this->search(['min_years' => 5])),
        );
        $this->assertSame(
            ['Exactly Five', 'Five Plus One'],
            $this->names($this->search(['min_years' => 5, 'active' => true])),
        );
    }

    public function test_active_false_and_no_filters(): void
    {
        $this->assertSame(['Inactive Ten'], $this->names($this->search(['active' => false])));
        $this->assertCount(4, $this->search([])['employees']);
    }

    public function test_department_is_matched_case_insensitively(): void
    {
        $data = $this->search(['department' => ' sales ']);

        $this->assertSame('Sales', $data['filters_applied']->department);
        $this->assertCount(3, $data['employees']);
    }

    public function test_unknown_department_fails_with_the_valid_list(): void
    {
        try {
            $this->search(['department' => 'Marketing']);
            $this->fail('Expected a ValidationException');
        } catch (ValidationException $e) {
            $this->assertStringContainsString('Valid: Engineering, Sales.', $e->errors()['department'][0]);
        }
    }

    public function test_search_result_includes_the_employee_models_for_the_app(): void
    {
        $result = app(SearchEmployeesTool::class)->execute(['highlighted' => true]);

        $this->assertSame(['Five Plus One'], $result->employees->pluck('name')->all());
    }

    public function test_stats_use_the_same_rule(): void
    {
        $stats = app(GetEmployeeStatsTool::class)->execute([])->data;

        $this->assertSame(4, $stats['total']);
        $this->assertSame(3, $stats['active']);
        $this->assertSame(1, $stats['inactive']);
        $this->assertSame(1, $stats['highlighted']);
        $this->assertSame(6.0, $stats['average_years_of_service']); // (5 + 5 + 4 + 10) / 4
        $this->assertSame(
            ['Engineering' => ['total' => 1, 'active' => 1, 'highlighted' => 0],
                'Sales' => ['total' => 3, 'active' => 2, 'highlighted' => 1]],
            $stats['by_department'],
        );
    }
}
