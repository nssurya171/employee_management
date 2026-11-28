<?php

namespace Tests\Unit;

use App\Models\Employee;
use Illuminate\Support\Carbon;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/**
 * Unit tests for the 5-year highlight rule and years of service.
 * Extends the Laravel TestCase only so today() / casts work; no database is used.
 */
class EmployeeHighlightRuleTest extends TestCase
{
    private const TODAY = '2026-06-15';

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(Carbon::parse(self::TODAY.' 14:30:00'));
    }

    private function employee(string $joiningDate, bool $active = true): Employee
    {
        return new Employee(['joining_date' => $joiningDate, 'is_active' => $active]);
    }

    public static function highlightCases(): array
    {
        return [
            'active, exactly 5 years ago' => ['2021-06-15', true, false],
            'active, 5 years + 1 day ago' => ['2021-06-14', true, true],
            'active, 5 years - 1 day ago' => ['2021-06-16', true, false],
            'active, 4 years 11 months' => ['2021-07-15', true, false],
            'active, 10 years' => ['2016-06-15', true, true],
            'inactive, 10 years' => ['2016-06-15', false, false],
            'inactive, 5 years + 1 day' => ['2021-06-14', false, false],
            'active, joined today' => ['2026-06-15', true, false],
            'active, future joining date' => ['2027-01-01', true, false],
        ];
    }

    #[DataProvider('highlightCases')]
    public function test_is_highlighted(string $joiningDate, bool $active, bool $expected): void
    {
        $this->assertSame($expected, $this->employee($joiningDate, $active)->isHighlighted());
    }

    public static function yearsOfServiceCases(): array
    {
        return [
            'exactly 5 years' => ['2021-06-15', 5],
            '5 years - 1 day' => ['2021-06-16', 4],
            '5 years + 1 day' => ['2021-06-14', 5],
            '4 years 11 months' => ['2021-07-15', 4],
            'joined today' => ['2026-06-15', 0],
            'future joining date' => ['2027-01-01', 0],
        ];
    }

    #[DataProvider('yearsOfServiceCases')]
    public function test_years_of_service(string $joiningDate, int $expected): void
    {
        $this->assertSame($expected, $this->employee($joiningDate)->yearsOfService());
    }

    public function test_leap_day_joiner_is_highlighted_only_after_feb_28_five_years_later(): void
    {
        $employee = $this->employee('2020-02-29');

        // Five years after 2020-02-29 is taken as 2025-02-28 (Carbon's subYears from 2025-02-28).
        $this->assertFalse($employee->isHighlighted(Carbon::parse('2025-02-28')));
        $this->assertTrue($employee->isHighlighted(Carbon::parse('2025-03-01')));
    }

    public function test_today_uses_app_timezone_not_utc(): void
    {
        $this->assertSame('Asia/Kolkata', config('app.timezone'));

        // 20:00 UTC on Jun 14 is already 01:30 IST on Jun 15.
        $this->travelTo(Carbon::parse('2026-06-14 20:00:00', 'UTC'));

        $this->assertSame('2026-06-15', today()->toDateString());
        // Joined 2021-06-14: 5 years + 1 day in IST (green), but exactly 5 years in UTC.
        $this->assertTrue($this->employee('2021-06-14')->isHighlighted());
    }

    public function test_time_of_day_does_not_matter(): void
    {
        $this->travelTo(Carbon::parse(self::TODAY.' 23:59:59'));
        $this->assertFalse($this->employee('2021-06-15')->isHighlighted());

        $this->travelTo(Carbon::parse(self::TODAY.' 00:00:00'));
        $this->assertFalse($this->employee('2021-06-15')->isHighlighted());
    }
}
