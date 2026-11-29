# CO2014 — Assignment 2: implementation context and task ownership

**Group:** CC01 – Group 04 · Duolingo-inspired learning platform · 29 Nov 2026

**Inputs:** `Introduction of Ass2.docx` (official requirements), `PHÂN CÔNG — BÀI TẬP LỚN 2_ HỆ CƠ SỞ DỮ LIỆU.docx` (team contract, sections 1–7), `ASSIGNMENT_1_CONTEXT.md` (design baseline), and `CO2014_Assignment_2-main.zip` (snapshot 28 Nov 2026, e274acc813cfdc920c657f9e833392a83e4444aa). This note documents the supplied snapshot, not the live GitHub repository. Reinspect the live working tree before coding.

## 1. Scope and grading requirements

A2 turns the A1 data model into a functioning MySQL database and a small database-connected demonstration application. It is NOT a requirement to implement a complete Duolingo clone. The official assignment allows MySQL or SQL Server; the group chose MySQL 8 (schema targets ≥8.0.16, comments indicate tested on 8.4) running in Docker, DBeaver for SQL, and Python Flask + PyMySQL for the app. Do not migrate to another technology stack.

| Part | Points | Official requirements |
|---|---:|---|
| 1.1 | 2 | Implement ALL designed tables, PK/FK, data and semantic constraints from A1. Use CHECK/UNIQUE/NOT NULL where possible; triggers only where direct declarative constraints do not suffice. |
| 1.2 | 1 | Meaningful sample data, ≥5 rows for every table. |
| 2.1 | 1 | Insert/update/delete stored procedures for ONE selected table (USERS); validate constraints with specific errors; define when deletion is permitted/blocked and its purpose. |
| 2.2.1 | Within 2.2 (1 total) | Business constraint requiring trigger validation; identify INSERT/UPDATE/DELETE operations that could violate it; demonstrate success and failure. |
| 2.2.2 | Within 2.2 (1 total) | Trigger(s) computing one derived attribute; cover relevant DML and compute dependencies first. Provide executable demos. |
| 2.3 | 1 | Two read-only query procedures with input parameters used in WHERE/HAVING. One joins ≥2 tables, WHERE, ORDER BY. Other joins ≥2 tables with aggregate functions, GROUP BY, HAVING, WHERE, ORDER BY. At least one uses USERS (2.1 table). Demonstrate calls. |
| 2.4 | 1 | Two functions with input validation, query results used for computation/validation, IF and/or loops and cursor use; demonstrate calls. |
| 3.1 | 1 | Form supporting create/update/delete for USERS via the 2.1 procedures. |
| 3.2 | 1 | List retrieved via 2.3 procedure related to USERS; searchable, sortable, user-provided query filters, validation, specific logical error handling; update/delete directly accessible from the list. |
| 3.3 | 1 | Screen demonstrating at least one additional procedure or function (2.3/2.4). |

Note: the official rubric gives 1 point for 2.2 in total; no separate point split is specified. The prose for 2.3 says two or more tables, while rubric shorthand says `> 2 bảng`; the group plans three tables for 2.3a and should ensure the other procedure is sufficiently complex. All members must personally contribute at least one Part 2 item and understand ALL routines; no Part 2 contribution = no Assignment 2 score. Avoid duplicative logic and meaningless seed data. App must connect to the actual database; all app writes must call 2.1 procedures, never direct CRUD SQL. These rules come from official §§1–3 and General Note.

## 2. Team ownership — approved allocation

| Member | Main responsibility | Part 2 contribution | Files owned |
|---|---|---|---|
| Nguyễn Kiên Đức (2452278) | 1.1 schema; integrate final demo; validate full SQL chain | 2.2.1 SC8 constraint trigger(s) | `sql/01_schema.sql`, `sql/02a_trigger_sc8.sql`, `sql/07_demo.sql` |
| Trần Hoàng Phúc (2453013) | 1.2 meaningful seed data | 2.2.2 derived XP trigger(s) | `sql/02b_trigger_xp.sql`, `sql/06_seed.sql` |
| Nguyễn Tất Đạt (2452248) | shared Flask foundation; screen 3.1; LaTeX report and submission | 2.1 USERS CRUD procedures | `sql/03_users_crud.sql`, `app/app.py`, `app/db.py`, `app/templates/base.html`, `app/screens/user_form.py`, `app/templates/user_form.html`, report |
| **Dương Triệu Minh Duy (2452191)** | **3.2 user list/search UI** | **2.3a user search procedure; 2.4a streak function** | **`sql/04a_search_users.sql`, `sql/05a_fn_streak.sql`, `app/screens/user_list.py`, `app/templates/user_list.html`** |
| Trần Tiến Hưng (2452434) | 3.3 leaderboard/progress UI | 2.3b course leaderboard procedure; 2.4b course progress function | `sql/04b_leaderboard.sql`, `sql/05b_fn_progress.sql`, `app/screens/leaderboard.py`, `app/templates/leaderboard.html` |

Each member creates their own local `app/.env`; never commit credentials. Official team plan says commit directly to main; automated coding agent must not push/commit or alter other people's files without explicit approval. This is a safety/workflow recommendation, not a change to the group's Git convention.

### Dependencies and business contracts for teammates

- Đức: finalize schema naming; SC8 requires enrollment, prerequisite completion, valid CompletedAt (not before enrollment or in future). Team plan names INSERT/UPDATE LESSON_COMPLETION, DELETE COURSE_ENROLLMENT, UPDATE LESSON.PrerequisiteLessonID as violation paths; audit additional paths such as deleting prerequisite completion or changing enrollment date without taking over his file. Cascade deletes in MySQL do not invoke row triggers. Integrate all demo blocks in `07_demo.sql`.
- Phúc: ≥5 rows per table, realistic Vietnamese names and relative dates via CURDATE/NOW. Maintain CourseXP before TotalXP on completion INSERT/UPDATE/DELETE; WeeklyXP + rank refresh if implemented. Seed runs after triggers. Ensure scenarios covering dual roles, multiple courses, consecutive/gapped/no activity, duplicate surnames, date ranges, league participants, blocked/successful deletes, both classroom privacy settings, subscription statuses and four submission statuses. Do not edit Phúc's seed to implement Duy's tests.
- Đạt: `sp_InsertUser`, `sp_UpdateUser`, `sp_DeleteUser` for USERS. Insert creates at least one subclass in same transaction. Delete blocks managing instructor and active Super subscriber, cleans both directions of USER_FOLLOWS, then cascades permitted dependent records; refresh relevant league ranks. Coordinate routine signatures, errors, UI route names and edit-form behavior. Shared Blueprint registration and layout are his responsibility.
- Hưng: date-filtered course leaderboard with aggregation, grouping and HAVING min XP; `fn_CourseProgress(p_LearnerID,p_CourseID)` cursor counts completed lessons relative to course total with existence/enrollment validation. Screen 3.3 course/date/min XP and selected learner progress. Keep this distinct from Duy's account search/streak logic.

## 3. Snapshot inspection — what already exists

Repository root is `CO2014_Assignment_2-main/` within supplied ZIP. Read actual files in the active repository rather than assuming snapshot is latest.

```text
CO2014_Assignment_2-main/
  README.md                      # minimal title, UTF-16 in snapshot
  .gitignore                     # .env, .env.example
  .vscode/settings.json
  sql/
    01_schema.sql                # 18 tables, 22 triggers, 6 procedures; schema owner
    02a_trigger_sc8.sql           # empty in snapshot
    02b_trigger_xp.sql            # empty
    03_users_crud.sql             # 3 procedure stubs; not functional CRUD
    04a_search_users.sql          # EMPTY — Duy
    04b_leaderboard.sql           # empty
    05a_fn_streak.sql             # EMPTY — Duy
    05b_fn_progress.sql           # empty
    06_seed.sql                   # empty
    07_demo.sql                   # partial demos (SC8 and schema), undefined session variables rely on seed/setup
  app/
    app.py                       # Flask, imports/registers 3 Blueprints; home counts USERS
    db.py                        # connection + call_proc + query helpers
    screens/
      user_form.py               # stub blueprint with /users/new
      user_list.py               # EMPTY — Duy
      leaderboard.py             # empty
    templates/
      base.html                  # shared nav and flash messages, content block
      user_form.html             # empty
      user_list.html             # EMPTY — Duy
      leaderboard.html           # empty
```

Static snapshot facts: `app.py` imports `bp` from empty `user_list.py` and `leaderboard.py`, so the full app cannot import successfully in the supplied state. `base.html` refers to `home`, `user_form.new_user`, `user_list.user_list`, and `leaderboard.leaderboard`. Duy can implement their own `bp` and endpoint but must coordinate unresolved shared dependencies. `user_form` has no confirmed edit route in snapshot. No Docker Compose file, tests, dependency manifest or real `.env` in archive. `app/db.py` imports `dotenv` and PyMySQL, uses DictCursor, utf8mb4, autocommit=True; `call_proc(name,args)` and `query(sql,params)` return `(rows,error)`; errors expose MySQL message. The snapshot contains a development fallback DB password and Flask secret; never repeat secrets or use these as production configuration. No execution of SQL/Flask was performed in preparing this note.

### Existing physical schema relevant to Duy

- `USERS`: UserID INT AUTO_INCREMENT PK; Username VARCHAR(30) UQ; Email VARCHAR(254) UQ; PasswordHash VARCHAR(64); JoinDate DATE; FirstName/LastName VARCHAR(50); all NOT NULL. Do not return PasswordHash in any list. Case/accent collation utf8mb4_0900_as_ci (case-insensitive, accent-sensitive).
- `LEARNER`: UserID INT PK/FK USERS; GemsBalance, HeartsCount, CurrentStreak, DailyGoalXP, TotalXP INT NOT NULL with defaults 0,5,0,20,0 respectively. LeagueID, WeeklyXP, CurrentRank nullable INT. `TotalXP` is materialized in A2, maintained by Phúc's trigger work. `CurrentStreak` is a stored field but Duy's function computes from available completion dates, not from that stored value.
- `INSTRUCTOR`: UserID INT PK/FK USERS; SchoolName VARCHAR(150) required; Department VARCHAR(100) and TeacherBio VARCHAR(1000) nullable; VerifiedStatus BOOLEAN default FALSE.
- `LESSON_COMPLETION`: (LearnerID INT, LessonID INT) composite PK; CompletedAt DATETIME, EarnedXP INT, Accuracy DECIMAL(5,2), all non-null. One row per learner/lesson. DATE(CompletedAt) gives the recorded activity date under agreed DB timezone. Multiple completions on same day count as one day; lesson replays overwrite records. No attempt history.
- `COURSE_ENROLLMENT` etc. support tests and dependencies; see `ASSIGNMENT_1_CONTEXT.md` and live `01_schema.sql`. Do not introduce a ROLE table; membership is represented by existence of subclass rows.

### Current CRUD procedure signatures (snapshot; confirm with Đạt before integrating)

```sql
sp_InsertUser(p_Username VARCHAR(30), p_Email VARCHAR(254),
              p_Password VARCHAR(100), p_FirstName VARCHAR(50), p_LastName VARCHAR(50),
              p_JoinDate DATE, p_IsLearner BOOLEAN, p_IsInstructor BOOLEAN,
              p_SchoolName VARCHAR(150), p_Department VARCHAR(100))
-- Stub SELECT 0 AS NewUserID; this is NOT evidence of working insert.
sp_UpdateUser(p_UserID INT, p_Username VARCHAR(30), p_Email VARCHAR(254),
              p_Password VARCHAR(100), p_FirstName VARCHAR(50),
              p_LastName VARCHAR(50), p_JoinDate DATE)
sp_DeleteUser(p_UserID INT)
```

The snapshot does not establish blank-password semantics for update, edit route, final result sets or exact business error codes. Duy's list must reuse Đạt's edit form and call delete with confirmed interface; no reimplementation of 2.1. If interface is missing, report the dependency and test in an isolated harness where possible, not by modifying Đạt's files or claiming success with the stubs.

## 4. Duy's deliverables — detailed task contract

### 4.1 `sql/04a_search_users.sql` — Part 2.3a

**Required form:** read-only stored procedure; `USE DuolingoDB;`, drop/recreate own routine, `DELIMITER $$` and restore `DELIMITER ;`, naming `sp_...` with `p_...` inputs. Name `sp_SearchUsers` is a proposed integration name, not a pre-existing routine. Confirm latest contract before freezing it.

**Required behavior:** search by keyword (Username, Email, first/last/full name), role, join-date range, and parameterized sorting. Use USERS joined to LEARNER and INSTRUCTOR (three tables, LEFT JOIN to retain instructor-only/learner-only accounts). Return one row per USER, even if both roles exist. Do not expose password hashes. Only SELECT-based retrieval logic plus parameter validation; no writes, DDL within the routine, or unrelated mutation.

**Proposed interface — agree with app and owner before freezing:**

| Input | Type (proposal) | Semantics |
|---|---|---|
| `p_Keyword` | VARCHAR(254) | NULL/trimmed empty = no search; otherwise case-insensitive substring with DB collation; decide/document literal wildcard handling. |
| `p_Role` | VARCHAR(20) | `all`, `learner`, `instructor`, `both`; learner/instructor filters include dual-role users; `both` requires both rows. Optional exclusive filters only if agreed. |
| `p_FromDate`, `p_ToDate` | DATE | Nullable open bounds, inclusive; reject inverted interval. |
| `p_SortBy` | VARCHAR(20) | allowlisted keys e.g. `name`, `username`, `email`, `join_date`, `xp`; map to actual columns. |
| `p_SortDir` | VARCHAR(4) | `asc` or `desc`; reject unsupported. |

Return aliases proposal: `UserID`, `Username`, `Email`, `FirstName`, `LastName`, `JoinDate`, `IsLearner`, `IsInstructor`, `Role`, `TotalXP`, optional relevant profile info or `Streak` if safe integration permits. Instructor-only XP should be NULL (not a fictitious zero). Use stable UserID tie-break and explicitly handle NULLs for XP sort. Use separate CASE expressions for text/date/numeric ordering and separate ASC/DESC cases; never put numeric and text columns into one CASE or concatenate untrusted SQL. Invalid role/sort/date params raise meaningful `SIGNAL SQLSTATE '45000'` with unique 503xx error code and message ≤128 characters. Expected no-match result is an empty list, not an error.

**Function ordering dependency:** `04a` executes before `05a`. Avoid assuming `fn_CurrentStreak` exists at 04a creation; safest proposed design is search proc independent of streak function and call function for learner rows via parameterized SELECT after both scripts loaded. Prefer a bounded/set-based enrichment query for returned UserIDs if practical; avoid unnecessary N+1 round trips. Alternatively confirm MySQL supports the creation/call dependency in clean-chain test before invoking function inside procedure. Do not silently move file order or duplicate streak logic.

### 4.2 `sql/05a_fn_streak.sql` — Part 2.4a

**Required signature from assignment:** `fn_CurrentStreak(p_UserID)` (INT input, integer or NULL result). Use SQL stored function, `READS SQL DATA`, cursor, IF/loop, query-based validation/computation; appropriate non-determinism declaration because table state and CURDATE affect result. MySQL cursor/handler declarations must follow syntax ordering. Avoid sharing NOT FOUND handler across unrelated validation selects in a way that prematurely ends the loop.

**Business behavior per team contract:**
- NULL input → specific SIGNAL error, code 504xx.
- Unknown user → specific SIGNAL error, code 504xx distinct from NULL.
- Existing instructor-only user → NULL (not error, so list can display N/A).
- Existing LEARNER including dual-role → count consecutive distinct completion dates ending at today using `CURDATE()` (DB date, agreed TZ). If today absent, return 0; if there is a gap, stop at first gap. No completed lessons → 0. Yesterday-only grace is not in team contract; do not introduce unless confirmed.
- Count multiple lessons on same date only once, ignore future dates defensively if applicable, cursor over distinct DATE(CompletedAt) for user, ordered newest first. No changes to stored `CurrentStreak` or XP. No invented freeze or attempt history. State that result reflects current completion records; cannot reconstruct overwritten replay days.

**Required verification:** learner with 3 consecutive days through today → 3; many lessons today → still 1 day; gap before today → count suffix only; yesterday-only → 0; empty activity → 0; dual-role learner works; instructor-only → NULL; NULL and non-existent ID → 504xx errors. Use fixtures from seed or isolated rollback-safe demo data.

### 4.3 `app/screens/user_list.py` — Part 3.2 backend

**Required form:** Flask Blueprint compatible with `app.py`: `bp = Blueprint('user_list', __name__)`; endpoint `user_list.user_list` expected by shared layout. Proposed GET route `/users`; actual URL must be coordinated with latest app. Read query parameters, normalize/validate, invoke `db.call_proc` with confirmed procedure name/args, enrich streak using `fn_CurrentStreak` as agreed, render `user_list.html` with actual data and preserved filters. No direct SELECT from USERS to replace the search procedure; SELECT calling function is allowed. No SQL writes outside 2.1 proc calls.

Provide delete action through POST (proposed `/users/<int:user_id>/delete`), confirmation on UI, invoke `sp_DeleteUser` with selected UserID, preserve filters on redirect using safe local query parameters, show precise flash success/error messages. Never treat an empty result from a successful DML procedure as failure; equally do not mistake stub success for real deletion. Use parameterized SQL and Flask helpers, avoid raw SQL interpolation or unescaped HTML. Handle DB failures and input errors clearly. Reuse `user_form` endpoint for create and edit; no duplicate create/edit form or direct UPDATE. Edit endpoint unavailable in snapshot, coordinate with Đạt rather than invent a permanent route in his module. No exposure of password hash or sensitive credentials. If additional auth/CSRF requirements are agreed, use shared app mechanism; do not add unrelated framework changes.

### 4.4 `app/templates/user_list.html` — Part 3.2 presentation layer

**Required form:** Jinja template extending `base.html`, use content block and existing flash conventions (`ok` / `err`). Minimal academic-demo UI, consistent with shared layout; no React/Next/Flutter or heavy libraries. Include a search field (username/email/name), role dropdown, from/to date controls, sort field/direction, submit and reset; list table with readable account identifiers, name, email, join date, roles (learner/instructor/both), XP as applicable, calculated streak (N/A instructor-only, 0 for learner no current streak), edit/delete actions and optionally Add user link to screen 3.1. Show empty and error states; preserve filters; confirm deletion; use clear labels, keyboard-accessible native inputs, escaped template values. User's requested UI is an admin-like demo of database functions, not a full Duolingo design system.

**Definition of done for Duy:** both SQL objects actually created and callable in MySQL 8; procedure uses joined retrieval with parameterized WHERE + ORDER BY; function uses cursor and validation; UI invokes real proc and function against real DB; role/date/keyword/sort correctness incl. overlap; edit links to real existing form; delete calls real CRUD proc and shows allowed/blocked outcomes; no unintended file changes; 2–4 real screenshots (include SQL and app success/error evidence) and 2–3 English sentences per item for report, plus demo SQL sent to Đức. If teammate implementation not present, clearly mark integrated tests BLOCKED rather than fabricating screenshots or results.

## 5. Test and demonstration matrix

| Area | Test case | Expected result |
|---|---|---|
| Search | no filters, both-role account | all users once, two role flags true for overlap |
| Search | keyword matches username/email/name incl. Vietnamese; no match | correct subset/empty state; no accidental duplication |
| Search | role learner/instructor/both | membership semantics documented; both included where appropriate |
| Search | inclusive date range, only one boundary | correct dates; invalid reversed range rejected |
| Search | XP sort for 2, 20, 100; text/date sort; ties | numeric 2<20<100 ascending, separate type CASE; deterministic tie order; NULL policy |
| Search | invalid role, sort key, direction; suspicious strings | 503xx meaningful errors, safe search; no SQL injection |
| Streak | today and preceding dates, duplicates same day, gap | distinct days, stop on gap |
| Streak | no today, empty activity, instructor-only, dual role | 0, 0, NULL, learner value respectively |
| Streak | NULL, unknown ID | specific 504xx errors |
| UI | query filters, sorted data and streak | real proc/function results match SQL demo |
| UI | edit from selected row | navigate to Đạt's screen 3.1, preserve relevant context if agreed |
| UI | confirmed/cancelled delete; blocked active subscription or managed class | actual delete only after confirmation and correct specific DB errors; cancellation no write |
| Integration | valid UTF-8, bad inputs, DB unavailable | validation and useful error state, no stack trace shown to user |

Tests should query actual generated data rather than assume specific UserIDs; create extra isolated rows only when necessary, with prerequisite/enrollment and existing constraints respected, using transaction + rollback where routines do not commit internally. CRUD routines may manage their own transactions, so use disposable database/fixtures for destructive tests. Expected SIGNAL demos can stop a script runner; run separately or document expected error/continuation behavior with owner, no claim entire batch runs with zero errors if negative cases intentionally fail. Never overwrite teammates' seed or `07_demo.sql`; send standalone demo block as handoff. Proposed additional evidence/test files outside four owned code paths require explicit permission or may be produced as separate local handoff artifacts outside repo.

## 6. Shared integration rules and milestones

- DB name `DuolingoDB`, uppercase table names; MySQL Linux case sensitivity; utf8mb4. Team suggests timezone Asia/Ho_Chi_Minh for server clock. Use environment variables `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`. `app/db.py` uses `python-dotenv` too; typical local dependencies Flask, PyMySQL, python-dotenv, cryptography. Check environment and use isolated venv if needed. Do not hardcode credentials or edit shared configuration without owner.
- Run SQL in exact order: `01_schema.sql → 02a_trigger_sc8.sql → 02b_trigger_xp.sql → 03_users_crud.sql → 04a_search_users.sql → 04b_leaderboard.sql → 05a_fn_streak.sql → 05b_fn_progress.sql → 06_seed.sql → 07_demo.sql`. `01_schema.sql` DROPS DuolingoDB: use fresh disposable DB/container, not user's valuable existing database. DBeaver Execute SQL Script (Alt+X) or mysql client; routine delimiters are client commands, not sent as SQL through PyMySQL. Use actual local DB connection details; never expose credentials in outputs.
- SQL naming: sp_..., fn_..., trg_Table_Action, p_...; `SIGNAL SQLSTATE '45000'` message ≤128 chars. 501xx CRUD, 502xx triggers, 503xx query procs, 504xx functions, 51xxx schema. MySQL functions `READS SQL DATA`; row triggers NEW/OLD; no update of triggering table itself; cascades skip triggers. Respect latest schema and owner signatures; report any discrepancies before changing anything.
- App: one Blueprint + own template per screen, reuse shared `db.py` and layout. All app CRUD through 2.1. No new dependencies unless necessary and approved.

| Date (2026) | Team milestone / Duy action |
|---|---|
| 26 Nov | schema setup and name freeze (verify actual status) |
| 28 Nov | skeleton integration, schema + routine interface agreement. Snapshot shows incomplete skeleton; actual current status not verified. |
| 30 Nov | Đức/Phúc finish triggers before seed |
| **01 Dec** | Duy completes SQL 04a + 05a; full 01→06 chain after seed |
| **02 Dec** | Duy integrates app with real routines, tests, sends demo block to Đức |
| **03 Dec** | Duy finishes 3.2, sends final code, screenshots, English descriptions to Đạt; group 01→07 and three screens |
| 04–05 Dec | review report, bug fixes only |
| **06 Dec** | Đạt submits report + full SQL/app code; presentation rehearsal before scheduled defense |

## 7. Report handoff and decisions not yet settled

Đạt owns the report (LaTeX template A1). Duy supplies final files, named screenshots such as `2.3a_search_ok.png`, `2.3a_invalid_range.png`, `2.4a_streak_cases.png`, `3.2_user_list.png`, `3.2_delete_blocked.png` as needed within requested 2–4 screenshots or agreed expansion; English descriptions (2–3 sentences each), and demo block to Đức. Capture actual evidence only. Example report wording (update after tests):

- 2.3a: The search procedure retrieves registered users by joining USERS with the LEARNER and INSTRUCTOR subclasses. It applies user-supplied keyword, role and date filters and supports type-safe parameterized ordering without duplicating dual-role accounts.
- 2.4a: The streak function validates the user and traverses distinct lesson-completion dates with a cursor to count consecutive active days ending today. It returns NULL for instructor-only accounts and reports invalid user inputs explicitly.
- 3.2: The user-list screen calls the search procedure and displays computed streaks with filter and sorting controls. Editing reuses the user form and deletion calls the shared CRUD procedure, surfacing database validation messages.

**Unconfirmed interface choices:** name/signature/result aliases of 2.3a, exact role-filter semantics, case/accent/wildcard policy, sort defaults, edit endpoint, final CRUD return/error behavior, local Docker environment, actual teammates' implementation/seed availability. Suggested contracts above are implementation proposals, not already accepted group decisions. Keep implementation bounded; confirm through latest repo and teammate contract. Do not redesign the EERD, add league history or new entities, change role/XP/CRUD semantics, or implement other members' tasks. The only main deliverables for Duy are the four owned code files, demo/evidence/report handoff, and knowledge of all Part 2 routines for presentation.
