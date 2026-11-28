<?php

namespace Tests\Feature;

use App\Models\Employee;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

class EmployeeApiTest extends TestCase
{
    use RefreshDatabase;

    private Employee $exactlyFive;

    private Employee $fivePlusOneDay;

    private Employee $almostFive;

    private Employee $inactiveTen;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(Carbon::parse('2026-06-15 10:00:00'));

        $this->exactlyFive = Employee::factory()->active()->joinedOn('2021-06-15')
            ->create(['name' => 'A Exactly Five', 'department' => 'Sales']);
        $this->fivePlusOneDay = Employee::factory()->active()->joinedOn('2021-06-14')
            ->create(['name' => 'B Five Plus One', 'department' => 'Sales']);
        $this->almostFive = Employee::factory()->active()->joinedOn('2021-07-15')
            ->create(['name' => 'C Almost Five', 'department' => 'Engineering']);
        $this->inactiveTen = Employee::factory()->inactive()->joinedOn('2016-06-15')
            ->create(['name' => 'D Inactive Ten', 'department' => 'Sales']);
    }

    private function ids($response): array
    {
        return collect($response->json('data'))->pluck('id')->all();
    }

    public function test_index_lists_all_employees_with_expected_shape(): void
    {
        $response = $this->getJson('/api/employees');

        $response->assertOk()
            ->assertJsonCount(4, 'data')
            ->assertJsonPath('meta.total', 4)
            ->assertJsonPath('meta.as_of', '2026-06-15')
            ->assertJsonStructure([
                'data' => [[
                    'id', 'name', 'email', 'designation', 'department', 'joining_date',
                    'years_of_service', 'is_active', 'is_highlighted', 'created_at', 'updated_at',
                ]],
                'meta' => ['total', 'filters', 'as_of'],
            ]);

        // Ordered by name
        $this->assertSame('A Exactly Five', $response->json('data.0.name'));
    }

    public function test_index_computes_highlight_and_years_of_service(): void
    {
        $data = collect($this->getJson('/api/employees')->json('data'))->keyBy('id');

        $this->assertFalse($data[$this->exactlyFive->id]['is_highlighted']);
        $this->assertSame(5, $data[$this->exactlyFive->id]['years_of_service']);
        $this->assertSame('2021-06-15', $data[$this->exactlyFive->id]['joining_date']);

        $this->assertTrue($data[$this->fivePlusOneDay->id]['is_highlighted']);
        $this->assertFalse($data[$this->almostFive->id]['is_highlighted']);
        $this->assertSame(4, $data[$this->almostFive->id]['years_of_service']);
        $this->assertFalse($data[$this->inactiveTen->id]['is_highlighted']);
        $this->assertSame(10, $data[$this->inactiveTen->id]['years_of_service']);
    }

    public function test_filter_active(): void
    {
        $this->assertEqualsCanonicalizing(
            [$this->exactlyFive->id, $this->fivePlusOneDay->id, $this->almostFive->id],
            $this->ids($this->getJson('/api/employees?active=1')->assertOk()),
        );

        $this->assertSame(
            [$this->inactiveTen->id],
            $this->ids($this->getJson('/api/employees?active=0')->assertOk()),
        );
    }

    public function test_filter_highlighted_matches_per_employee_flag(): void
    {
        $response = $this->getJson('/api/employees?highlighted=1')->assertOk();
        $this->assertSame([$this->fivePlusOneDay->id], $this->ids($response));
        $response->assertJsonPath('meta.filters.highlighted', true);

        $this->assertEqualsCanonicalizing(
            [$this->exactlyFive->id, $this->almostFive->id, $this->inactiveTen->id],
            $this->ids($this->getJson('/api/employees?highlighted=0')),
        );
    }

    public function test_filter_department(): void
    {
        $this->assertEqualsCanonicalizing(
            [$this->exactlyFive->id, $this->fivePlusOneDay->id, $this->inactiveTen->id],
            $this->ids($this->getJson('/api/employees?department=Sales')),
        );

        $this->getJson('/api/employees?department=Unknown')
            ->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.total', 0);
    }

    public function test_filters_combine(): void
    {
        $this->assertSame(
            [$this->fivePlusOneDay->id],
            $this->ids($this->getJson('/api/employees?active=1&highlighted=1&department=Sales')),
        );
    }

    public function test_invalid_filters_return_422(): void
    {
        $this->getJson('/api/employees?active=maybe&highlighted=yes')
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['active', 'highlighted']);

        $this->getJson('/api/employees?department='.str_repeat('x', 101))
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['department']);
    }

    public function test_show_returns_single_employee(): void
    {
        $this->getJson("/api/employees/{$this->fivePlusOneDay->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $this->fivePlusOneDay->id)
            ->assertJsonPath('data.name', 'B Five Plus One')
            ->assertJsonPath('data.is_highlighted', true)
            ->assertJsonPath('data.years_of_service', 5)
            ->assertJsonPath('meta.as_of', '2026-06-15');
    }

    public function test_show_returns_404_json_for_missing_employee(): void
    {
        $this->getJson('/api/employees/999999')
            ->assertNotFound()
            ->assertJsonStructure(['message']);
    }

    public function test_show_returns_404_for_non_numeric_id(): void
    {
        $this->getJson('/api/employees/abc')->assertNotFound();
    }
}
