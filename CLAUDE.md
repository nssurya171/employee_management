# CLAUDE.md — Employee Management

Project rules for Claude Code. Read this before every task.

## Project
Employee Management app (Laravel backend + Flutter frontend + AI agent).
- **Never mention any company name** in code, comments, docs, commit messages or seed data (use generic sample company/employee names only).
- Show all employees.
- Highlight in **green** employees who are **active AND have more than 5 years** of service.
- Include an AI agent that answers questions about employees by calling our own API (tool calling).

## Repo layout
```
/backend   → Laravel (PHP 8.2+), MySQL
/mobile    → Flutter app
/docs      → screenshots, architecture notes
README.md, AI_USAGE.md, PLAN.md, CLAUDE.md
```

## Business rule (single source of truth)
- `years_of_service` = full years between `joining_date` and today.
- `is_highlighted` = `is_active === true` AND joining_date is **strictly more than 5 years ago**
  (joined exactly 5 years ago today → NOT highlighted).
- The rule is computed **only in the backend** (one place: `Employee` model / service). Flutter just reads `is_highlighted`.

## Backend conventions
- Laravel latest stable, API routes under `/api`.
- Use Eloquent API Resources for responses; consistent JSON: `{ "data": ..., "meta": ... }`.
- Validate all input with Form Requests.
- Business logic in service classes (`app/Services`), controllers stay thin.
- Secrets only in `.env` (`LLM_API_KEY`, `LLM_MODEL`, `LLM_PROVIDER`). Never commit `.env`; keep `.env.example` updated.
- Tests with PHPUnit/Pest: feature tests for every endpoint, unit tests for the 5-year rule edge cases.

## Flutter conventions
- State: Riverpod. HTTP: Dio. Structure: `lib/core`, `lib/features/<feature>/{data,domain,presentation}`.
- Base URL from `--dart-define=API_BASE_URL=...` (default `http://10.0.2.2:8000/api` for Android emulator).
- Every screen handles loading, error (with retry), and empty states.
- No API keys in the Flutter app — the app talks only to our Laravel backend.
- Widget tests for the highlight logic display.

## AI agent rules
- Agent lives in the backend (`app/Services/Agent`). Flutter only calls `POST /api/agent/ask`.
- Tools are **read-only** (e.g. `search_employees`, `get_employee_stats`). No create/update/delete tools.
- Validate tool arguments against a schema before executing.
- Cap the tool-call loop (max 5 iterations) and set request timeouts.
- Return structured output: `{ "answer": string, "employees": [ids], "tool_calls": [...] }`.
- Log tool calls (not the API key) for debugging.

## How to work
- Do one PLAN.md step at a time. Stop at the end of each step and summarise what changed.
- Before saying a step is done: run the tests (`php artisan test` / `flutter test`) and `flutter analyze`.
- Prefer small, readable code over clever code. Explain non-obvious decisions in comments or README.
- Do not add packages without saying why.
- Never run git commit or git push. The developer commits manually. At the end of each step, suggest a commit message instead.