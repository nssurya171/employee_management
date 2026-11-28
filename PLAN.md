# PLAN.md — Step-by-step build plan

Give Claude one step at a time, e.g. **"Do Step 1 from PLAN.md"**.
Check the box after you have reviewed and tested the step yourself.

---

## Step 0 — Setup (you, ~20 min)
- [x] Create the GitHub repo `employee_management` and clone it
- [ ] Copy `CLAUDE.md` and `PLAN.md` into the repo root
- [x] Check installs: `php -v` (8.2+), `composer -V`, `mysql --version`, `flutter doctor`
- [ ] Create the MySQL database `employee_management`
- [ ] First commit: `chore: add project plan and AI instructions`

## Step 1 — Laravel backend
- [ ] Create the Laravel project in `/backend`, connect MySQL through `.env`
- [ ] Migration `employees`: id, name, email (unique), designation, department, joining_date (date), is_active (bool), timestamps
- [ ] `Employee` model with `yearsOfService()` and `isHighlighted()` (see the rule in CLAUDE.md)
- [ ] Factory + seeder with ~20 employees, including these edge cases:
  - active, joined exactly 5 years ago → NOT green
  - active, joined 5 years + 1 day ago → green
  - active, 4 years 11 months → NOT green
  - inactive, 10 years → NOT green
- [ ] `GET /api/employees` with optional filters `?active=1&highlighted=1&department=Sales`
- [ ] `GET /api/employees/{id}`
- [ ] Tests: unit tests for the rule, feature tests for both endpoints
- [ ] ✅ Done when: `php artisan test` passes and `curl localhost:8000/api/employees` returns JSON

## Step 2 — Flutter app
- [ ] Create the Flutter project in `/mobile` (Riverpod, Dio)
- [ ] Employee model + repository + provider
- [ ] Employee list screen: name, designation, department, joining date, years of service, Active/Inactive badge
- [ ] Highlighted employees → green card (plus a small "5+ yrs" tag, so color is not the only signal)
- [ ] Filter chips: All / Active / Highlighted
- [ ] Pull-to-refresh, loading / error (retry) / empty states
- [ ] Widget test: highlighted employee renders green, others don't
- [ ] ✅ Done when: the app runs on the emulator against the local API, `flutter test` and `flutter analyze` are clean

## Step 3 — AI agent
> ⚠️ Update this step after reading the full "AI & Agentic Development" section of the assignment.
- [ ] `config/llm.php` + `.env.example` entries (provider, model, key)
- [ ] `LlmClient` interface + one implementation (Gemini / OpenAI / Claude)
- [ ] Tools: `search_employees(department?, active?, min_years?, highlighted?)`, `get_employee_stats()`
- [ ] `AgentService`: send question + tool definitions → run tool calls → loop (max 5) → structured answer
- [ ] `POST /api/agent/ask` `{ "question": "..." }` with validation (max length) and rate limiting
- [ ] Tests with a **fake LLM client** (no real API calls in tests)
- [ ] Flutter "Ask AI" screen: text input, answer, list of matching employees
- [ ] ✅ Done when: "Who in Sales has more than 5 years and is active?" gives a correct answer that matches the list

## Step 4 — Docs & submit
- [ ] `README.md`: overview, architecture diagram, setup (backend + mobile), how to run tests, screenshots, assumptions (e.g. the exact-5-years rule)
- [ ] `AI_USAGE.md`: tools used (Claude Code in VS Code), what AI wrote vs what you changed, how you validated it (tests, manual checks, bugs you caught)
- [ ] Add screenshots to `/docs`
- [ ] Final check: clone the repo fresh and follow your README to make sure it works
- [ ] Search the repo for any company name before pushing: `grep -ri "<company>" .` should return nothing
- [ ] Push and send the GitHub link to HR

---

## Notes for AI_USAGE.md (fill as you go)
Write down here whenever AI got something wrong and you fixed it — this is gold for the interview.
-