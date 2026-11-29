# TASK CONTRACT — CO2014 Assignment 2 / Duy's implementation (2.3a + 2.4a + 3.2)

Act as the implementation and test engineer for Dương Triệu Minh Duy's assigned work in the shared CO2014 Assignment 2 repository. Your goal is to deliver the user-search stored procedure, current-streak stored function, and user-list Flask screen with real MySQL integration. Be efficient, scope-bound, and evidence-driven. You own the technical HOW; the following defines WHAT, constraints, and acceptance criteria.

## 1. Read first — source precedence

Read `ASSIGNMENT_1_CONTEXT.md`, `ASSIGNMENT_2_CONTEXT.md` (in the docs/context directory or wherever the user placed them), and the original EERD image if needed. If provided, inspect the original assignment brief, team allocation and A1 report. Read the actual repository's `sql/01_schema.sql`, `sql/03_users_crud.sql`, `app/app.py`, `app/db.py`, `app/screens/user_form.py`, `app/templates/base.html`, and the four owned files. Inspect current Git status/diff and teammate updates. The context files describe a 28 Nov 2026 snapshot; do not assume live code is identical. Use the actual agreed schema and routine interfaces for implementation, official brief for rubric, group allocation for scope, A1 report for conceptual reasoning. Report any conflict rather than silently editing other owners' files.

## 2. Scope and boundaries

Only modify these four existing code files:

- `sql/04a_search_users.sql` — Part 2.3a
- `sql/05a_fn_streak.sql` — Part 2.4a
- `app/screens/user_list.py` — Part 3.2 backend
- `app/templates/user_list.html` — Part 3.2 template

Treat all other repo files as read-only, especially schema, CRUD, triggers, seed, demo, shared app/db/base, leaderboard and user form. Do not rename columns/tables, add tables, rewrite the database model, introduce new frameworks, change other members' work, or commit/push/reset Git without explicit approval. Preserve existing changes. Local test/evidence scripts and handoff notes may be prepared outside the tracked repo; request approval for new tracked files or cross-owner changes. Keep any temporary database isolated. `01_schema.sql` drops DuolingoDB; never execute it against an existing shared or valuable database. Never reveal credentials or store .env in Git.

## 3. Deliverables and non-negotiable behavior

### A — SQL search (2.3a)
Implement a read-only `sp_SearchUsers` (proposed name; reuse confirmed interface if one exists). Join USERS, LEARNER, INSTRUCTOR, preserve instructor-only and learner-only accounts, return each USER once. Include meaningful keyword (username/email/name), role, inclusive nullable join-date range, allowlisted sorting parameters. Distinguish overlapping roles, document filtering behavior and output aliases. Use WHERE + ORDER BY and separate CASE expressions for text/date/numeric sorting and ASC/DESC, stable tie-break; never mix numeric/text in CASE or interpolate user SQL. Validate invalid input with 503xx SIGNAL and clear messages. Do not return PasswordHash. Empty results are valid.

### B — SQL streak (2.4a)
Implement `fn_CurrentStreak(p_UserID INT)` using cursor, IF/loop, query-based validation and calculation, READS SQL DATA and appropriate routine declarations. Count consecutive **distinct** completion dates ending today based on DATE(CompletedAt) and CURDATE() in DB timezone. Return 0 if today has no activity, no activity at all, or as dictated by first gap; count each day once. Existing nonlearner (instructor-only) returns NULL; NULL or nonexistent UserID SIGNAL with distinct 504xx error. Dual-role user with learner row follows learner logic. Do not use stored CurrentStreak as the answer or write to tables. No replay/freeze history redesign. Respect 04a-before-05a execution order; choose a compatible integration and demonstrate clean SQL loading.

### C — Flask screen (3.2)
Implement `bp` compatible with shared import and endpoint `user_list.user_list`. Reuse `db.call_proc` / `db.query`, `base.html` and existing user form. Query real search proc with validated user-provided controls; show calculated streak through real function, using efficient parameterized retrieval. Maintain role/name/email/date/XP columns as appropriate, filter/sort controls, clear empty/error states and readable layout. Add edit link to actual 3.1 form and POST delete with explicit confirmation invoking `sp_DeleteUser`. Use specific proc error messages and redirect/flash pattern. Do not implement own INSERT/UPDATE/DELETE SQL or duplicate form. Do not expose password hashes. Preserve filter state and handle DB failures without raw stack traces. Minimal professional Flask/Jinja UI, not a complete Duolingo frontend.

## 4. Execution workflow

1. **Read-only preflight.** Identify latest schema, routine interfaces, existing uncommitted changes, owner boundaries, environment, and exact blockers. Check whether `sp_DeleteUser`, edit endpoint, seed, XP trigger, and all registered Blueprints are real or still stubs. Establish contract for search params/result aliases and streak retrieval. If a teammate dependency is missing, continue independent work; do not implement their scope. State assumptions if a contract is not yet settled. Use context defaults only as clearly labeled proposals.
2. **Implement SQL first.** Follow team naming, `USE DuolingoDB`, `DROP ... IF EXISTS` only for your routines, DELIMITER $$ ... $$ then DELIMITER ;, uppercase identifiers, specific error codes. Run focused tests in disposable MySQL 8 DB if available. Do not silently bypass constraints. For expected failures, record actual errors; prepare seed-dependent cases with rollback-safe fixtures or isolated DB. Avoid installing or reconfiguring system-wide software without user approval.
3. **Implement Flask integration.** Reuse shared helpers and confirmed route signatures, handle real proc result/error contract. Work around absent dependencies only in an external test harness if possible, never by replacing teammate source or returning fake data in production path. If the entire application is blocked by an empty Blueprint or stub CRUD, mark integration BLOCKED and specify exact owner/interface needed.
4. **Verify and hand off.** Test all acceptance cases below, inspect git diff and ensure only four owned files modified. Prepare runnable demo SQL for Đức (not editing 07_demo.sql), and 2–4 actual screenshots + 2–3 English report sentences per item for Đạt. Provide evidence only from executed tests; distinguish PASS, FAIL, BLOCKED, and NOT RUN. Explain the implementation so Duy can demonstrate and defend both Part 2 objects. Do not claim actual testing if only static inspection occurred.

## 5. Acceptance criteria (must be measurable)

- `sp_SearchUsers` uses three-table joined query with WHERE + ORDER BY; correctly returns learner-only, instructor-only and dual-role accounts; no duplicate rows, no password hash. Keyword, role, date boundaries, no-match cases correct; numeric XP sorting works for e.g. 2/20/100; invalid filter/sort inputs produce specific 503xx errors. SQL routine is read-only.
- `fn_CurrentStreak` genuinely uses cursor and query-based validation; test today+previous days, multiple lessons/day, gap, yesterday-only, no lessons, dual-role, instructor-only, NULL, unknown user; results match contract and 504xx validation. No data mutation. Works with binary logging configuration as allowed by MySQL setup.
- Screen 3.2 uses real MySQL search proc and function, filters/sorts from UI, clear empty and error states. Edit reuses 3.1. Delete POST calls actual `sp_DeleteUser`, allowed deletion is verified by querying DB, blocked cases show specific error and preserve record. No direct app CRUD. No unrelated UI or dependencies.
- SQL loads in team order 01→02a→02b→03→04a→04b→05a→05b→06→07 on disposable DB when teammate files are complete; report incomplete prerequisites rather than pretending. Confirm no accidental changes to others' files.
- Output summary includes: (1) files changed; (2) SQL signatures/result aliases and route contracts; (3) key implementation decisions and assumptions; (4) test commands, observed results, expected failure cases, and blockers; (5) demo SQL and English report text; (6) evidence paths if actually captured; (7) coordination needed from Đức/Phúc/Đạt/Hưng. No fabricated success or screenshots. Stop after bounded task; don't expand into full app or redesign.

Proceed with independent implementation after read-only preflight if the working tree and agreed scope are safe. Escalate only material schema/interface conflicts, destructive operations, or permission boundaries; don't ask for approval for every routine-level coding detail. Human retains authority over merge/push and shared-file changes.
