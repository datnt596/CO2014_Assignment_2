# CO2014 — Assignment 1: Database design baseline

**Project:** Duolingo-inspired language-learning platform · HCMUT CSE · CC01, Group 04 · Academic year 2026–2027

**Purpose:** Preserve the conceptual and relational design of Assignment 1 for Assignment 2 implementation. This is a design reference, not a replacement for the executable MySQL schema. Do not infer that this is Duolingo's actual internal database.

## 0. Source of truth and version boundaries

- `CO2014_Assignment1_Group-4_v3.pdf`: submitted-design baseline supplied by the group. Section 1.1 (printed pp. 1–6), 1.2 (pp. 7–14), 1.3 (pp. 15–18), 2 (p. 19), 3 (pp. 20–24). PDF page numbers are four greater than printed Arabic page numbers.
- `Entities list(1).docx`: drawing and relational mapping specification (Part A: 11 entities and 14 relationships; Part B: 18 tables).
- `assignment1-eerd.png`: original EERD supplied by the user, copied without editing. See section 3.
- Assignment 2 snapshot: `CO2014_Assignment_2-main.zip`, archive comment `e274acc813cfdc920c657f9e833392a83e4444aa`, 28 Nov 2026. `sql/01_schema.sql` describes itself as based on report v4; only v3 report was supplied. Do not assume the two report versions are identical. Runtime table/column names, data types and constraints must follow the checked-out SQL, not this conceptual note. Changes observed in the snapshot are recorded separately in section 6.

## 1. Business and data requirements

The reference application is Duolingo (https://www.duolingo.com), including Duolingo for Schools. The report studies structured short language lessons, gamification, freemium subscriptions, the virtual shop, social following, weekly leagues and educator-managed classrooms. Reference screenshots (report figures 1–9) illustrate course catalog, profile, leaderboard, shop, learning path, interactive exercise and classroom dashboards. Reference-app features are not automatically database requirements.

The proposed system has two principal actors. A **Learner** enrolls in courses, completes lessons, earns XP, maintains Gems/Hearts/streak/daily goals, competes in a league, purchases virtual items, may subscribe to Super Duolingo, joins classrooms and submits assignments. An **Instructor** manages classrooms, chooses their course, creates assignments and reviews submissions. Any USER may follow another USER. A user can hold both roles. Educational content follows COURSE → UNIT → LESSON; lessons may have prerequisites. Assignments are XP-target tasks with dates and exercise types; no direct assignment-to-unit/lesson link exists. Course enrollment and classroom membership are separate; enrollment and lesson completion are separate as well.

### Scope and deliberate limits

- The A1 conceptual narrative focuses on language learning; the reference discusses math/music/chess but the A2 SQL explicitly allows those categories. Do not add new entities or UI for them in A2 without approval.
- One completion record per learner–lesson pair; replay updates that record. No attempt history or individual exercise responses. Streak history cannot be fully reconstructed if replay overwrites the only completion from an older date.
- CurrentStreak is a stored learner attribute; no separate daily activity/streak-freeze log or achievement table.
- Current weekly league membership only; no history of learner ranks across league instances, promotion/relegation jobs or prize ledger. `LEAGUE` is a weekly instance, not just a tier catalog. Scheduling and reward policy are not defined by A1.
- Shop catalog and purchase history, but no current inventory/equipment table; purchase history alone cannot establish current holdings after consumption.
- At most one current/latest subscription record per learner, updated on renewal; no billing/payment history.
- No separate LANGUAGE, EXERCISE, ACHIEVEMENT, NOTIFICATION or ADMINISTRATOR entity. Do not add these for A2.

## 2. Entity list (conceptual EERD)

`PK` = key attribute; `partial` = weak-entity partial key; `derived` = computed conceptually; `{...}` = multivalued. Ordinary attributes are single-valued unless otherwise specified. FullName and Schedule are composite. Optionality below follows the mapping specification.

| # | Entity | Type | Attributes | Unique / identification |
|---|---|---|---|---|
| 1 | USER | Superclass | UserID, Username, Email, PasswordHash, JoinDate, FullName(FirstName, LastName) | PK UserID; Username and Email individually unique |
| 2 | LEARNER | Subclass | inherited UserID, GemsBalance, HeartsCount, CurrentStreak, DailyGoalXP, /TotalXP | UserID inherited |
| 3 | INSTRUCTOR | Subclass | inherited UserID, SchoolName, Department (optional), TeacherBio (optional), VerifiedStatus | UserID inherited |
| 4 | COURSE | Strong | CourseID, Title, SourceLanguage, TargetLanguage, Category, /TotalLearners | PK CourseID; Title unique |
| 5 | UNIT | Weak | UnitNumber (partial), UnitTitle, LearningObjective, GuidebookText (optional) | (CourseID, UnitNumber) |
| 6 | LESSON | Strong | LessonID, Title, LessonOrder, BaseXPReward, LessonType | PK LessonID |
| 7 | LEAGUE | Strong | LeagueID, TierName, TierOrder, WeekStartDate, WeekEndDate, MinXPToPromote | PK LeagueID |
| 8 | SHOP_ITEM | Strong | ItemID, ItemName, Category, GemCost, MaxEquipLimit | PK ItemID; ItemName unique |
| 9 | SUBSCRIPTION | Strong | SubscriptionID, PlanType, Price, StartDate, EndDate, Status | PK SubscriptionID |
| 10 | CLASSROOM | Strong | ClassroomID, ClassName, ClassCode, PrivacySetting, /StudentCount | PK ClassroomID; ClassCode unique |
| 11 | ASSIGNMENT | Weak | AssignmentNo (partial), AssignmentTitle, TargetXP, Schedule(StartDate, DueDate), {ExerciseTypes} | (ClassroomID, AssignmentNo) |

### Attribute meanings and modeling rationale

- USER: shared account identity and authentication; PasswordHash is not plaintext; FullName is flattened into FirstName/LastName. LEARNER holds current learning state, INSTRUCTOR holds school/profile/verification data. Their identities are the same UserID, not independently generated IDs. The specialization is **total + overlapping**: every user has at least one role and may have both. A learner/instructor row is a USER instance, not a separate account.
- COURSE: SourceLanguage is the instructional language; TargetLanguage is the studied language; Category classifies subject/course. UNIT: local numbering, objective and optional guidebook. UNIT identity depends on COURSE. LESSON has its own ID, even though it belongs to a UNIT. LessonOrder is position within a unit; prerequisite is a separate dependency. BaseXPReward is the base XP; EarnedXP is actual recorded XP.
- ENROLLS_IN: CourseXP is XP for this learner in this course; COMPLETES supplies completion timestamp, XP and accuracy. TotalXP is the sum across courses; TotalLearners counts enrollment rows, not completions.
- LEAGUE: TierOrder is ordered league tier, dates bound a weekly instance; MinXPToPromote is a threshold; WeeklyXP and CurrentRank belong to membership, not the league itself. Rank and XP are current values. No algorithm for promotion/demotion is specified beyond SC10.
- SHOP_ITEM: GemCost is unit cost, MaxEquipLimit is item holding/equipping limit according to item use. Purchase timestamp allows repeated purchases. GemsBalance is current balance, not purchase history. SUBSCRIPTION is optional and separate to avoid subscription-specific NULLs for free accounts.
- CLASSROOM: instructor owns/manages class, course is reused, unique ClassCode identifies/accesses class. StudentCount counts membership. ASSIGNMENT is weak because AssignmentNo is only unique inside its owning classroom; Schedule comprises two dates, ExerciseTypes may contain multiple values. SUBMITS describes per-learner assignment progress/time/accuracy, not lesson completion.

## 3. EERD (Chen notation extended with specialization)

![Original Assignment 1 EERD](assignment1-eerd.png)

The original diagram is also Figure 10 in the report (printed p. 19 / PDF p. 23). The machine-readable relationship inventory below is intended for coding agents that cannot inspect images. `A min..max` means the number of B instances a single A may participate with; similarly for B. This avoids ambiguity between endpoint labels in Chen/Crow's Foot notation.

| # | Relationship | A (per A) | B (per B) | Kind | Relationship attributes |
|---|---|---|---|---|---|
| 1 | FOLLOWS | USER follower 0..N | USER followee 0..N | Recursive N:M | FollowedDate |
| 2 | PREREQUISITE_OF | LESSON prerequisite 0..N dependents | LESSON dependent 0..1 prerequisite | Recursive 1:N | — |
| 3 | HAS_UNIT | COURSE 1..N | UNIT 1..1 | Identifying 1:N | — |
| 4 | HAS_ASSIGNMENT | CLASSROOM 0..N | ASSIGNMENT 1..1 | Identifying 1:N | — |
| 5 | SUBSCRIBES | LEARNER 0..1 | SUBSCRIPTION 1..1 | 1:1 | — |
| 6 | CONTAINS_LESSON | UNIT 1..N | LESSON 1..1 | Regular 1:N | — |
| 7 | COMPETES_IN | LEAGUE 0..N | LEARNER 0..1 | Regular 1:N | WeeklyXP, CurrentRank |
| 8 | MANAGES_CLASS | INSTRUCTOR 0..N | CLASSROOM 1..1 | Regular 1:N | — |
| 9 | TEACHES_COURSE | COURSE 0..N | CLASSROOM 1..1 | Regular 1:N | — |
| 10 | ENROLLS_IN | LEARNER 0..N | COURSE 0..N | N:M | EnrolledDate, CourseXP |
| 11 | COMPLETES | LEARNER 0..N | LESSON 0..N | N:M | CompletedAt, EarnedXP, Accuracy |
| 12 | PURCHASES | LEARNER 0..N | SHOP_ITEM 0..N | N:M | PurchaseDate (timestamp), Quantity, GemsSpent |
| 13 | JOINS_CLASS | LEARNER 0..N | CLASSROOM 0..N | N:M | JoinedDate |
| 14 | SUBMITS | LEARNER 0..N | ASSIGNMENT 0..N | N:M | Status, TimeSpent, AccuracyScore |

Specialization USER → LEARNER/INSTRUCTOR is total (double line to specialization circle) and overlapping (`o`). It is not counted among the 14 relationships. A double rectangle denotes weak entity; double diamond denotes identifying relationship; underlined attribute denotes key; dashed underline denotes partial key; double oval denotes multivalued; dashed oval denotes derived; branching ovals denote composite; double participation line means minimum ≥1, single line minimum 0. Note: the supplied overview image does not visibly label JoinedDate on JOINS_CLASS; it is explicitly present in the report and entity list. Do not omit the column based on the picture.

## 4. Original Assignment 1 relational schema (18 tables)

The list is the logical mapping, not literal CREATE TABLE SQL. All PK columns and listed nonoptional attributes are NOT NULL; optional fields are marked `?`. `UQ` = unique. Composite FK columns must be referenced together, not independently. No separate table for regular 1:N or identifying links: FKs are absorbed on the N-side. A1 omitted the three derived attributes from base tables.

| Table | Primary key | Other columns | Foreign keys / unique constraints |
|---|---|---|---|
| USER | UserID | Username, Email, PasswordHash, JoinDate, FirstName, LastName | UQ Username; UQ Email |
| LEARNER | UserID | GemsBalance, HeartsCount, CurrentStreak, DailyGoalXP, LeagueID?, WeeklyXP?, CurrentRank? | UserID → USER; LeagueID → LEAGUE |
| INSTRUCTOR | UserID | SchoolName, Department?, TeacherBio?, VerifiedStatus | UserID → USER |
| COURSE | CourseID | Title, SourceLanguage, TargetLanguage, Category | UQ Title |
| LESSON | LessonID | Title, LessonOrder, BaseXPReward, LessonType, CourseID, UnitNumber, PrerequisiteLessonID? | (CourseID,UnitNumber) → UNIT; PrerequisiteLessonID → LESSON |
| LEAGUE | LeagueID | TierName, TierOrder, WeekStartDate, WeekEndDate, MinXPToPromote | — |
| SHOP_ITEM | ItemID | ItemName, Category, GemCost, MaxEquipLimit | UQ ItemName |
| SUBSCRIPTION | SubscriptionID | LearnerID, PlanType, Price, StartDate, EndDate, Status | LearnerID → LEARNER.UserID; UQ LearnerID |
| CLASSROOM | ClassroomID | ClassName, ClassCode, PrivacySetting, InstructorID, CourseID | InstructorID → INSTRUCTOR.UserID; CourseID → COURSE; UQ ClassCode |
| UNIT | CourseID, UnitNumber | UnitTitle, LearningObjective, GuidebookText? | CourseID → COURSE |
| ASSIGNMENT | ClassroomID, AssignmentNo | AssignmentTitle, TargetXP, StartDate, DueDate | ClassroomID → CLASSROOM |
| USER_FOLLOWS | FollowerID, FolloweeID | FollowedDate | both IDs → USER.UserID |
| COURSE_ENROLLMENT | LearnerID, CourseID | EnrolledDate, CourseXP | LearnerID → LEARNER.UserID; CourseID → COURSE |
| LESSON_COMPLETION | LearnerID, LessonID | CompletedAt, EarnedXP, Accuracy | LearnerID → LEARNER.UserID; LessonID → LESSON |
| ITEM_PURCHASE | LearnerID, ItemID, PurchaseDate | Quantity, GemsSpent | LearnerID → LEARNER.UserID; ItemID → SHOP_ITEM |
| CLASSROOM_ENROLLMENT | LearnerID, ClassroomID | JoinedDate | LearnerID → LEARNER.UserID; ClassroomID → CLASSROOM |
| ASSIGNMENT_SUBMISSION | LearnerID, ClassroomID, AssignmentNo | Status, TimeSpent, AccuracyScore? | LearnerID → LEARNER.UserID; (ClassroomID,AssignmentNo) → ASSIGNMENT |
| ASSIGNMENT_EXERCISE_TYPE | ClassroomID, AssignmentNo, ExerciseType | — | (ClassroomID,AssignmentNo) → ASSIGNMENT |

Mapping count: 3 superclass/subclass + 6 strong + 2 weak + 6 N:M + 1 multivalued = 18. Joined subclass strategy (Option 8A) supports overlap via shared PK/FK and total specialization via additional integrity rules; FK alone cannot ensure every USER has a role. FullName/Schedule are flattened. Separate SUBSCRIPTION has UNIQUE NOT NULL LearnerID to enforce 1:1 while avoiding empty plan/date/status fields in LEARNER. PurchaseDate is part of the purchase composite key. Derived formulas:

- TotalXP(u) = COALESCE(SUM(LESSON_COMPLETION.EarnedXP for u), 0).
- CourseXP(u,c) = COALESCE(SUM(EarnedXP for u joined to LESSON where CourseID=c), 0).
- TotalLearners(c) = COUNT(COURSE_ENROLLMENT rows for c).
- StudentCount(k) = COUNT(CLASSROOM_ENROLLMENT rows for k).
- WeeklyXP(u) = XP earned through COMPLETES during the current league week per SC10; the lack of attempt history limits reconstruction after replay.

## 5. Semantic constraints SC1–SC15 (A1 report §1.3)

These are business rules, not a claim that every rule is already enforced by the A2 snapshot. Use the final report's semantic section rather than older draft values for conflicting status/privacy definitions.

| Rule | Domain | Requirement |
|---|---|---|
| SC1 | USER | Valid email; Username nonempty/no spaces; PasswordHash stores hash only; JoinDate ≤ today; FirstName and LastName nonempty; Username and Email unique. |
| SC2 | LEARNER | GemsBalance and CurrentStreak nonnegative integers; HeartsCount 0–5; DailyGoalXP positive and chosen from offered values (e.g. 10,20,30,50). |
| SC3 | FOLLOWS | No self-follow; FollowedDate ≥ both JoinDates and ≤ today; directed follower/followee pair unique. |
| SC4 | Classroom role separation | A dual-role user cannot join as learner a classroom they manage as instructor. |
| SC5 | COURSE | SourceLanguage ≠ TargetLanguage; Title unique across courses. |
| SC6 | UNIT, LESSON | UnitNumber positive and consecutive from 1 within course; LessonOrder positive and unique within unit; BaseXPReward > 0. |
| SC7 | PREREQUISITE_OF | No self-prerequisite or cycles; prerequisite in same course and earlier (lower UnitNumber, or same unit/lower LessonOrder). |
| SC8 | COMPLETES | Learner enrolled in lesson's course and prerequisite already completed (if any); CompletedAt ≥ EnrolledDate and ≤ current time; Accuracy 0–100; EarnedXP nonnegative integer; one record per learner/lesson, replay updates. |
| SC9 | XP and counts | TotalXP=sum completion EarnedXP; CourseXP=sum corresponding course completion XP; TotalLearners=count enrollments; recalculate or compute on demand after relevant INSERT/UPDATE/DELETE. |
| SC10 | LEAGUE | End after start, exactly one week; positive TierOrder consistent/unique for tier; WeeklyXP nonnegative, should match XP during week; CurrentRank positive, unique in league, ≤ number of members; MinXPToPromote nonnegative. |
| SC11 | PURCHASES | Quantity ≥1; GemCost and MaxEquipLimit nonnegative; GemsSpent = Quantity × GemCost at purchase time; sufficient GemsBalance and deduct on recording purchase. |
| SC12 | SUBSCRIPTION | EndDate > StartDate; Price ≥0; allowed status Active/Expired/Cancelled (examples in report); Active only within period; expire after EndDate unless renewed; renewal updates existing row. |
| SC13 | CLASSROOM / JOINS_CLASS | Public or Private; unique ClassCode; correct code for private class; member enrolled in taught course, automatically create enrollment on join if absent; JoinedDate ≥ user's JoinDate; StudentCount=count memberships. |
| SC14 | ASSIGNMENT | DueDate ≥ StartDate; TargetXP >0; AssignmentNo positive and unique per classroom; at least one valid supported exercise type. |
| SC15 | SUBMITS | Only classroom members can submit; allowed statuses e.g. Not Started/In Progress/Submitted/Reviewed; only managing instructor can mark Reviewed; TimeSpent ≥0; AccuracyScore when recorded 0–100; one row per learner/assignment. |

Additional structural constraints from EERD: total/overlapping USER specialization; weak ownership; every course has ≥1 unit, every unit ≥1 lesson; optional current league/subscription, required classroom instructor/course. Minimum-owner participation may require transaction-level workflow enforcement beyond PK/FK.

## 6. Assignment 2 implementation differences (observed in `sql/01_schema.sql`)

The checked-out SQL is the physical integration contract. Do not silently rewrite it to match earlier documents. Owner: Đức. Snapshot is MySQL 8.0.16+ (comments report tested on 8.4), `DuolingoDB`, utf8mb4/utf8mb4_0900_as_ci. It contains 18 CREATE TABLE, 22 CREATE TRIGGER and 6 CREATE PROCEDURE statements, verified by static inspection only. Runtime execution was not performed here.

| Area | A1 logical design | A2 snapshot |
|---|---|---|
| User table | USER | USERS; integer AUTO_INCREMENT key, subclasses share int key |
| XP | TotalXP derived/omitted | LEARNER.TotalXP INT NOT NULL DEFAULT 0, materialized for Part 2.2.2; COURSE_ENROLLMENT.CourseXP stored; count attributes still on demand |
| Submission FK | Direct learner FK + assignment composite FK | (LearnerID, ClassroomID) → CLASSROOM_ENROLLMENT with ON DELETE CASCADE; assignment composite FK remains |
| Follow | USER→USER | USER_FOLLOWS references USERS in both directions, no delete cascade; CRUD owner cleans both directions |
| Course categories | Not enumerated in A1 entity list | Language, Math, Music, Chess; default Language |
| Lesson types | classification | Standard, Practice, Story, Review; default Standard |
| Classroom privacy / join | SC13 Public/Private; automatic course enrollment | CHECK Public/Private; trigger rule_ClassroomJoin auto-enrolls; correct code validation belongs to join workflow not stored in membership |
| Submission | SC15 states four examples | CHECK Not Started/In Progress/Submitted/Reviewed; score NULL before Submitted, required afterwards; time 0 for Not Started |
| League | weekly instance | Bronze, Silver, Gold, Sapphire, Ruby, Emerald, Amethyst, Pearl, Obsidian, Diamond (orders 1–10); inclusive 7 days = start + 6; refresh procedure ranks by WeeklyXP DESC then UserID |
| Shop | item catalog | Power-up, Boost, Hearts, Outfit; MaxEquipLimit=0 means not equippable; purchase INSERT validates/deducts; UPDATE blocked |
| Subscription | current/latest | Monthly, Annual, Family; Active/Expired/Cancelled; current-only; expiry UPDATE is documented, not scheduled |
| Exercise types | multivalued | Translation, Listening, Speaking, Reading, Matching, Fill in the Blank |

### Coverage and gaps to communicate, not unilaterally fix

- SC1 username regex 3–30, email regex and 64 hexadecimal hash, date trigger; 64 hex format alone does not prove secure password hashing. Existing SHA-256 contract is an educational schema constraint, not a production password-storage recommendation.
- SC2 range CHECKs; SC3 no-self and FK/PK plus date triggers; SC4/SC13 membership helper and instructor-change guard; SC5 CHECK/unique; SC6 unit insert/delete/update triggers and lesson order UNIQUE; SC7 prerequisite helper and triggers; SC8 single-row CHECKs exist, remaining trigger file `02a` is empty in snapshot; SC9 XP-maintenance trigger file `02b` empty, count on demand; SC10 league/rank CHECKs and helper/refresh proc exist, WeeklyXP maintenance may depend on Phúc's work; SC11 purchase validation/deduction trigger; SC12 period/status CHECKs and active-date trigger; SC14 valid exercise types and last-type deletion/update triggers (creation must insert at least one in workflow); SC15 composite membership FK and status/score/time CHECKs (instructor actor validation belongs to review workflow). Do not claim full SC1–SC15 enforcement simply because schema comments say so.
- Total specialization: last-role deletion protected by `trg_LEARNER_KeepRole` and `trg_INSTRUCTOR_KeepRole`; initial role creation needs atomic CRUD procedure. Direct parent INSERT alone is not enough. Minimum course/unit participation also requires care.
- A1 overview has a vague statement suggesting learner count from learning records; use ENROLLS_IN per §1.2.2 + SC9. Older Part1b draft privacy Code-Only, prior enrollment and three submission statuses are superseded for implementation by report SC13/15 and actual SQL. FOLLOWS remains USER–USER in the supplied final report and SQL, not LEARNER-only.
- A2 snapshot and A1 v3 use different version labels. Recheck latest repository before implementing; raise meaningful discrepancies with the file owner.

## 7. Source traceability and handoff

Use report §1.2 for definitions, §1.3 for SC1–15, Figure 10 and Entities list Part A for relationships, report §3 and Entities list Part B for mapping. A2 implementation should read `ASSIGNMENT_2_CONTEXT.md` and actual repository files. No SQL or application source is modified by this context document.
