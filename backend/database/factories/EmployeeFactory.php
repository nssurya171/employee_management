<?php

namespace Database\Factories;

use App\Models\Employee;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Employee>
 */
class EmployeeFactory extends Factory
{
    public const DEPARTMENTS = [
        'Sales' => ['Sales Executive', 'Account Manager', 'Sales Lead'],
        'Engineering' => ['Software Engineer', 'Senior Software Engineer', 'QA Engineer'],
        'HR' => ['HR Generalist', 'Recruiter'],
        'Finance' => ['Accountant', 'Financial Analyst'],
        'Marketing' => ['Marketing Specialist', 'Content Writer'],
        'Support' => ['Support Engineer', 'Support Lead'],
    ];

    public function definition(): array
    {
        $department = fake()->randomElement(array_keys(self::DEPARTMENTS));

        return [
            'name' => fake()->firstName().' '.fake()->lastName(),
            'email' => fake()->unique()->safeEmail(),
            'designation' => fake()->randomElement(self::DEPARTMENTS[$department]),
            'department' => $department,
            'joining_date' => fake()->dateTimeBetween('-12 years', 'now')->format('Y-m-d'),
            'is_active' => fake()->boolean(80),
        ];
    }

    public function active(): static
    {
        return $this->state(['is_active' => true]);
    }

    public function inactive(): static
    {
        return $this->state(['is_active' => false]);
    }

    public function joinedOn(\DateTimeInterface|string $date): static
    {
        return $this->state(['joining_date' => $date]);
    }
}
