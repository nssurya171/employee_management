<?php

namespace App\Models;

use Carbon\CarbonInterface;
use Database\Factories\EmployeeFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Scope;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

/**
 * Business rule (single source of truth, see CLAUDE.md):
 *  - years of service = full years between joining_date and today
 *  - highlighted      = active AND joined strictly more than 5 years ago
 *                       (joined exactly 5 years ago today => NOT highlighted)
 *
 * The PHP methods and the query scope both use highlightCutoff(), so the API
 * filter can never disagree with the per-employee flag.
 */
#[Fillable(['name', 'email', 'designation', 'department', 'joining_date', 'is_active'])]
class Employee extends Model
{
    /** @use HasFactory<EmployeeFactory> */
    use HasFactory;

    public const HIGHLIGHT_YEARS = 5;

    protected function casts(): array
    {
        return [
            'joining_date' => 'date',
            'is_active' => 'boolean',
        ];
    }

    /**
     * Employees must have joined strictly before this date to be highlighted.
     */
    public static function highlightCutoff(?CarbonInterface $asOf = null): CarbonInterface
    {
        return ($asOf ?? today())->copy()->startOfDay()->subYears(self::HIGHLIGHT_YEARS);
    }

    public function yearsOfService(?CarbonInterface $asOf = null): int
    {
        $asOf = ($asOf ?? today())->copy()->startOfDay();

        // A future joining date counts as 0, never negative.
        if ($this->joining_date->greaterThan($asOf)) {
            return 0;
        }

        return (int) $this->joining_date->diffInYears($asOf);
    }

    public function isHighlighted(?CarbonInterface $asOf = null): bool
    {
        return $this->is_active
            && $this->joining_date->lessThan(self::highlightCutoff($asOf));
    }

    #[Scope]
    protected function active(Builder $query, bool $active = true): void
    {
        $query->where('is_active', $active);
    }

    #[Scope]
    protected function highlighted(Builder $query, bool $highlighted = true, ?CarbonInterface $asOf = null): void
    {
        $cutoff = self::highlightCutoff($asOf)->toDateString();

        if ($highlighted) {
            $query->where('is_active', true)->whereDate('joining_date', '<', $cutoff);

            return;
        }

        $query->where(fn (Builder $q) => $q
            ->where('is_active', false)
            ->orWhereDate('joining_date', '>=', $cutoff));
    }

    /**
     * At least [years] full years of service, matching yearsOfService() >= years.
     * (Full years >= N  <=>  joined on or before today minus N years.)
     */
    #[Scope]
    protected function minYears(Builder $query, int $years, ?CarbonInterface $asOf = null): void
    {
        // yearsOfService() is never below 0 (future joiners count as 0), so
        // "at least 0 years" must match everyone, including future joiners.
        if ($years <= 0) {
            return;
        }

        $cutoff = ($asOf ?? today())->copy()->startOfDay()->subYears($years)->toDateString();

        $query->whereDate('joining_date', '<=', $cutoff);
    }

    #[Scope]
    protected function inDepartment(Builder $query, string $department): void
    {
        $query->where('department', $department);
    }
}
