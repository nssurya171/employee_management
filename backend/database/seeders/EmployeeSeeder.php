<?php

namespace Database\Seeders;

use App\Models\Employee;
use Illuminate\Database\Seeder;

class EmployeeSeeder extends Seeder
{
    /**
     * Seeds the 5-year-rule edge cases plus random employees (~20 total).
     *
     * Edge-case dates are relative to the day you seed. Re-run
     * `php artisan migrate:fresh --seed` on another day to reset them
     * (e.g. "exactly 5 years" becomes "5 years + 1 day" tomorrow).
     */
    public function run(): void
    {
        $today = today();

        $edgeCases = [
            // Active, joined exactly 5 years ago today -> NOT highlighted
            ['name' => 'Ananya Iyer', 'department' => 'Sales', 'designation' => 'Account Manager',
                'joining_date' => $today->copy()->subYears(5), 'is_active' => true],
            // Active, joined 5 years + 1 day ago -> highlighted
            ['name' => 'Rahul Menon', 'department' => 'Sales', 'designation' => 'Sales Lead',
                'joining_date' => $today->copy()->subYears(5)->subDay(), 'is_active' => true],
            // Active, 4 years 11 months -> NOT highlighted
            ['name' => 'Meera Pillai', 'department' => 'Engineering', 'designation' => 'Software Engineer',
                'joining_date' => $today->copy()->subYears(4)->subMonths(11), 'is_active' => true],
            // Inactive, 10 years -> NOT highlighted
            ['name' => 'Vikram Shah', 'department' => 'Finance', 'designation' => 'Accountant',
                'joining_date' => $today->copy()->subYears(10), 'is_active' => false],
        ];

        foreach ($edgeCases as $employee) {
            Employee::factory()->create([
                ...$employee,
                'email' => strtolower(str_replace(' ', '.', $employee['name'])).'@example.com',
            ]);
        }

        Employee::factory()->count(16)->create();
    }
}
