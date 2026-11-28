# Employee Management

A small employee directory with three parts:

- **Laravel API** (`/backend`): lists employees and decides who is highlighted.
- **Flutter app** (`/mobile`): shows the list, with highlighted employees in green.
- **AI agent** (in the backend): answers plain-English questions about employees by calling the API's own read-only tools through Gemini function calling.

**The rule:** an employee is **highlighted (green)** when they are **active AND have more than 5 years of service**. The rule lives in one place in the backend. The app only displays the `is_highlighted` flag it receives.

---

## Contents

- [Architecture](#architecture)
- [Screenshots](#screenshots)
- [Setup](#setup): [backend](#backend-laravel) · [mobile](#mobile-flutter)
- [Environment variables](#environment-variables)
- [API](#api)
- [Running the tests](#running-the-tests)
- [Assumptions](#assumptions)
- [Known limitations](#known-limitations)
- [Project structure](#project-structure)

---

## Architecture

```mermaid
flowchart LR
    subgraph Mobile["Flutter app (Riverpod + Dio)"]
        L["Employee list<br/>filters · legend · count"]
        A["Ask AI screen"]
        RP["Repositories"]
        L --> RP
        A --> RP
    end

    subgraph Backend["Laravel API"]
        C["Controllers<br/>+ Form Requests"]
        ES["EmployeeService"]
        M["Employee model<br/>5-year rule + scopes"]
        AG["AgentService<br/>max 5 LLM calls · 45s budget"]
        T["Read-only tools<br/>search_employees<br/>get_employee_stats"]
        FB["FallbackLlmClient<br/>model chain"]
        GC["GeminiClient"]
        DB[("MySQL")]

        C --> ES --> M --> DB
        C --> AG --> T --> ES
        AG --> FB --> GC
    end

    RP -- "GET /api/employees<br/>POST /api/agent/ask" --> C
    GC -- "HTTPS · key in header" --> G[("Gemini API")]
```

**Why it is built this way**

- **One source of truth for the rule.** `Employee::isHighlighted()` and the `highlighted` query scope share `Employee::highlightCutoff()`. The REST filter, the per-employee flag and the agent's tools therefore always agree, and a test checks this across hundreds of joining dates.
- **The agent reuses the API's code.** Its tools call `EmployeeService`, the same service behind `GET /api/employees`, so it cannot apply a different rule.
- **The app never talks to the LLM.** The Gemini key stays in `backend/.env`. Flutter only calls our backend.
- **Clean layers in Flutter.** Code is grouped by feature (`features/<feature>/{data,domain,presentation}`), with shared pieces in `core/` (Dio client, error mapping, theme).

**How the agent answers a question**

1. `POST /api/agent/ask` checks the question (3–500 characters) and applies a rate limit (10 per minute per IP).
2. `AgentService` sends the question, a system prompt and the two tool definitions to the LLM.
3. If the LLM asks for a tool, the arguments are validated: unknown arguments are rejected, types are checked, and department names are matched to the real ones ignoring case. The tool then runs and the result goes back to the LLM. Errors are returned to the LLM so it can correct itself.
4. The loop stops when the LLM gives a final answer, after at most **5** LLM calls, or once the 45-second time budget is used up.
5. Each LLM call goes through a **model chain**. If a model is overloaded (503) or times out, the next model is tried. Any other error, such as a bad key, a bad request or an exhausted quota, would fail on every model, so it is returned immediately.

---

## Screenshots

| Employee list | Highlighted filter | Ask AI | Change request (declined) |
|---|---|---|---|
| ![Employee list](docs/screenshots/employee-list.png) | ![Highlighted filter](docs/screenshots/highlighted-filter.png) | ![Ask AI answer](docs/screenshots/ask-ai.png) | ![Declined change request](docs/screenshots/ask-ai-refusal.png) |

---

## Setup

### Requirements

| Tool | Version used |
|---|---|
| PHP | 8.3+ (with `pdo_mysql`) |
| Composer | 2.x |
| MySQL | 8+ |
| Flutter | 3.44 (Dart 3.12) |
| Android emulator or iOS simulator | any recent |

### Backend (Laravel)

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
```

Create the database and set your MySQL credentials in `.env` (`DB_*`):

```bash
mysql -u root -e "CREATE DATABASE employee_management"
```

Then create the tables, add the sample data and start the API:

```bash
php artisan migrate --seed
php artisan serve            # http://localhost:8000
curl localhost:8000/api/employees
```

To use the AI agent, put a Gemini key in `LLM_API_KEY` in `.env`. You can get one at <https://aistudio.google.com/apikey>. Everything else works without a key.

> **About the seed data.** The seeder adds 20 employees, including four edge cases for the 5-year rule. Their joining dates are relative to the day you seed, so run `php artisan migrate:fresh --seed` again on another day to reset them. Otherwise, "exactly 5 years" becomes "5 years + 1 day" tomorrow and turns green.

### Mobile (Flutter)

Start the backend first, then:

```bash
cd mobile
flutter pub get
flutter run                  # Android emulator → http://10.0.2.2:8000/api
                             # iOS simulator    → http://localhost:8000/api
```

The API address comes from `--dart-define`:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000/api
```

**Physical phone on your Wi-Fi:** run the backend with `php artisan serve --host=0.0.0.0` and pass your computer's LAN IP as shown above. Debug builds allow plain HTTP only to `10.0.2.2`, `localhost` and `127.0.0.1` (see `android/app/src/debug/res/xml/network_security_config.xml`), so add your IP there too. Release builds are HTTPS-only.

---

## Environment variables

All of these go in `backend/.env`. `.env.example` lists them with safe placeholder values, and real values are never committed. The Flutter app has no secrets: its only setting is `API_BASE_URL`, passed with `--dart-define`.

| Variable | Default | Purpose |
|---|---|---|
| `APP_TIMEZONE` | `Asia/Kolkata` | Decides what "today" means for years of service and the 5-year rule |
| `DB_CONNECTION`, `DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD` | `mysql`, `127.0.0.1`, `3306`, `employee_management`, `root`, *(empty)* | MySQL connection |
| `LLM_PROVIDER` | `gemini` | Which `LlmClient` to use (only `gemini` is implemented) |
| `LLM_API_KEY` | *(none)* | Gemini API key. **Secret**: keep it in `.env` only |
| `LLM_MODEL` | `gemini-3.8-flash` | Model tried first |
| `LLM_FALLBACK_MODELS` | *(empty)* | Comma-separated models tried in order when the previous one returns 503 or times out, e.g. `gemini-3.1-flash-lite,gemini-flash-lite-latest` |
| `LLM_TIMEOUT` / `LLM_CONNECT_TIMEOUT` | `20` / `5` | Seconds per LLM HTTP call |
| `LLM_TOTAL_TIMEOUT` | `45` | Seconds per question. No new LLM call starts after this |
| `LLM_MAX_ITERATIONS` | `5` | LLM calls per question. Can be lowered but not raised above 5 |
| `LLM_RATE_LIMIT_PER_MINUTE` | `10` | `POST /api/agent/ask` requests per minute, per IP |
| `LLM_GEMINI_BASE_URL` | Google's v1beta URL | Override only for a proxy |

---

## API

All responses are JSON. Validation errors return `422` with field errors, and an unknown id returns `404`.

### `GET /api/employees`

Optional filters, which combine with AND: `active=1|0`, `highlighted=1|0`, `department=Sales`.

```json
{
  "data": [
    {
      "id": 2,
      "name": "Rahul Menon",
      "email": "rahul.menon@example.com",
      "designation": "Sales Lead",
      "department": "Sales",
      "joining_date": "2021-11-27",
      "years_of_service": 5,
      "is_active": true,
      "is_highlighted": true,
      "created_at": "2026-11-28T12:45:41+05:30",
      "updated_at": "2026-11-28T12:45:41+05:30"
    }
  ],
  "meta": { "total": 1, "filters": { "highlighted": true, "department": "Sales" }, "as_of": "2026-11-28" }
}
```

### `GET /api/employees/{id}`

Returns one employee in the same shape, as `{ "data": {...}, "meta": { "as_of": ... } }`.

### `POST /api/agent/ask`

```bash
curl -X POST localhost:8000/api/agent/ask \
  -H 'Content-Type: application/json' -H 'Accept: application/json' \
  -d '{"question":"Who in Sales has more than 5 years and is active?"}'
```

```json
{
  "answer": "I found 4 active employees in Sales with more than 5 years of service: ...",
  "employees": [ { "id": 10, "name": "...", "is_highlighted": true } ],
  "tool_calls": [
    { "name": "search_employees", "arguments": { "department": "Sales", "highlighted": true }, "ok": true, "result_count": 4 }
  ],
  "model": "gemini-3.5-flash-lite"
}
```

- `employees` uses the same objects as `/api/employees`, so the app can show them as normal cards. The list comes from the agent's **latest successful search**.
- `tool_calls` shows what the agent did, including rejected calls with an `error`.
- `model` is the model that gave the final answer, which may be a fallback model.
- Status codes: `422` for an invalid question, `429` when rate limited, and `503` when the AI is unavailable. In those cases the details go to the log, never to the client.

---

## Running the tests

The tests need **neither MySQL nor a Gemini key**. The backend tests use in-memory SQLite (`phpunit.xml`), and every LLM call uses a fake client. Any real HTTP request made during a test fails it, because `Http::preventStrayRequests()` is enabled.

```bash
cd backend && php artisan test          # unit + feature tests
cd mobile  && flutter analyze && flutter test
```

| Suite | What it covers |
|---|---|
| `backend/tests/Unit/EmployeeHighlightRuleTest` | The 5-year rule: exactly 5 years, 5 years ± 1 day, 4 years 11 months, inactive, future joining date, Feb 29, time of day, and the timezone around midnight IST |
| `backend/tests/Feature/EmployeeApiTest` | Both endpoints: response shape, every filter and combination, `422`, `404` |
| `backend/tests/Feature/Agent/MinYearsScopeTest` | The SQL filters give the same results as the PHP methods for hundreds of joining dates |
| `backend/tests/Feature/Agent/AgentToolsTest` | Tools reuse the rule; department matching; stats |
| `backend/tests/Feature/Agent/AskAgentEndpointTest` | The agent end to end with a fake LLM: tool loop, argument validation, the 5-call cap, declining changes without any tool call, model fallback, rate limit, validation, `503`, and the key never appearing in responses or logs |
| `backend/tests/Unit/Agent/GeminiClientTest`, `FallbackLlmClientTest` | The Gemini request and response format (via `Http::fake`), retries, error mapping, fallback order and logging |
| `mobile/test/...` | Model parsing, repository query parameters and error mapping, the card (green and "5+ yrs" tag only when `is_highlighted`), list states, filters, legend, count, alignment, and the Ask AI screen with fake repositories |

---

## Assumptions

- **"More than 5 years" is strict.** Someone who joined exactly 5 years ago today is **not** highlighted. From the next day, they are.
- **Years of service are full years** between `joining_date` and today, rounded down. A future joining date counts as 0.
- **"Today" uses `APP_TIMEZONE`** (`Asia/Kolkata`), not UTC. Otherwise, between midnight and 05:30 IST the server would still think it is the previous day, and people would turn green a few hours late.
- **Feb 29 joiners:** someone who joined on 2020-02-29 is highlighted from 2025-03-01. Five years later is taken as Feb 28, and "more than" means the day after.
- **Inactive employees are never highlighted**, however long they have worked.
- **`highlighted=0`** returns everyone who is not highlighted: inactive employees, or anyone with 5 years or less.
- **The agent's `min_years` filter** means "at least N full years" (inclusive). For "more than 5 years and active" the agent is told to use `highlighted=true`, the strict rule, instead.
- **The agent is read-only.** There are no create, update or delete endpoints or tools. Requests to change data are politely declined, with a related read-only action offered instead.

---

## Known limitations

- **No authentication.** The API is open, and the agent is protected only by a per-IP rate limit. Adding Sanctum would be the next step for a real deployment.
- **No pagination.** The list returns all employees, which is fine for the sample size.
- **Tests run on SQLite, production runs on MySQL.** The date filters use `whereDate` so they behave the same on both, and the filters were also checked by hand against MySQL. One difference remains: the REST `department` filter is case-insensitive on MySQL but case-sensitive on SQLite. The agent matches department names to the real ones itself, so it isn't affected.
- **Seed edge cases drift daily.** See the note in [Setup](#backend-laravel).
- **AI answers depend on the LLM.** Tests use a fake LLM, so they prove the agent's logic (validation, limits, the declined-change path), not the wording of real answers. The wording was checked by hand against Gemini.
- **`employees` in an agent answer comes from the latest successful search.** If the agent compares two separate searches, only the last one is shown as cards. The text answer still covers both.
- **Worst-case latency.** If every model in the chain times out late in a question, one request can take longer than the app's 90-second wait. The app then shows a timeout error.
- **Falling back between models partway through a question.** Gemini's tool-call data (thought signatures) is tied to the model that produced it. The chain sticks to one model per question as much as possible, but a switch in the middle of a multi-step answer could still be rejected by the next model.
- **The app does not display `model` yet.** It is returned by the API but not shown on the Ask AI screen.

---

## Project structure

```
backend/
  app/Models/Employee.php                 # 5-year rule + query scopes (single source of truth)
  app/Services/EmployeeService.php        # all employee reads (API + agent)
  app/Services/Agent/                     # AgentService, tools, LLM clients (Gemini, fallback chain)
  app/Http/{Controllers/Api,Requests,Resources}/
  config/llm.php                          # agent settings (from .env)
  database/{migrations,factories,seeders}/
  tests/{Unit,Feature,Support}/
mobile/
  lib/core/                               # config (API_BASE_URL), Dio client, AppException, theme
  lib/features/employees/{data,domain,presentation}/
  lib/features/agent/{data,domain,presentation}/
  test/                                   # fakes + unit and widget tests
docs/screenshots/
PLAN.md · CLAUDE.md · AI_USAGE.md
```
