<?php

namespace Tests\Feature\Agent;

use App\Models\Employee;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

/**
 * The min_years filter (SQL) must agree with yearsOfService() (PHP),
 * the same way the highlighted filter agrees with isHighlighted().
 */
class MinYearsScopeTest extends TestCase
{
    use RefreshDatabase;

    public function test_scopes_agree_with_model_methods_for_every_joining_date(): void
    {
        // Includes Feb 29 and the "exactly N years" boundaries.
        $this->travelTo(Carbon::parse('2026-03-01 09:00:00'));

        $start = Carbon::parse('2019-02-20');
        for ($day = 0; $day < 50; $day++) {
            foreach ([0, 365, 366, 730, 1461, 1826, 1827, 2557] as $offset) {
                Employee::factory()->joinedOn($start->copy()->addDays($day + $offset)->toDateString())
                    ->create(['is_active' => $day % 3 !== 0]);
            }
        }
        $all = Employee::all();

        foreach ([0, 1, 4, 5, 6, 7] as $years) {
            $this->assertEqualsCanonicalizing(
                $all->filter(fn (Employee $e) => $e->yearsOfService() >= $years)->pluck('id')->all(),
                Employee::query()->minYears($years)->pluck('id')->all(),
                "min_years={$years}",
            );
        }

        $this->assertEqualsCanonicalizing(
            $all->filter(fn (Employee $e) => $e->isHighlighted())->pluck('id')->all(),
            Employee::query()->highlighted()->pluck('id')->all(),
            'highlighted',
        );
    }
}
