<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class AskAgentRequest extends FormRequest
{
    public const MAX_LENGTH = 500;

    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        // TrimStrings middleware runs first, so "   " fails "required".
        return [
            'question' => ['required', 'string', 'min:3', 'max:'.self::MAX_LENGTH],
        ];
    }
}
