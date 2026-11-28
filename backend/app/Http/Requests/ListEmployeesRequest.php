<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ListEmployeesRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'active' => ['sometimes', 'boolean'],
            'highlighted' => ['sometimes', 'boolean'],
            'department' => ['sometimes', 'string', 'max:100'],
        ];
    }

    /**
     * Validated filters with booleans cast ("1"/"0"/"true"/"false" -> bool).
     *
     * @return array{active?: bool, highlighted?: bool, department?: string}
     */
    public function filters(): array
    {
        $filters = [];

        foreach (['active', 'highlighted'] as $key) {
            if ($this->has($key)) {
                $filters[$key] = $this->boolean($key);
            }
        }

        if ($this->filled('department')) {
            $filters['department'] = $this->string('department')->toString();
        }

        return $filters;
    }
}
