<?php

use App\Http\Controllers\Api\AgentController;
use App\Http\Controllers\Api\EmployeeController;
use Illuminate\Support\Facades\Route;

Route::get('/employees', [EmployeeController::class, 'index'])->name('employees.index');
Route::get('/employees/{employee}', [EmployeeController::class, 'show'])
    ->whereNumber('employee')
    ->name('employees.show');

// Each question costs real LLM calls, so it is rate limited (see AppServiceProvider).
Route::post('/agent/ask', [AgentController::class, 'ask'])
    ->middleware('throttle:agent')
    ->name('agent.ask');
