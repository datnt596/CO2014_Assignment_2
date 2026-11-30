/* =========================================================================
   CO2014 Assignment 2 - Part 1.1: tables and constraints (MySQL)
   Duolingo-inspired learning platform (CC01, Group 04)

   Source: Assignment 1 report v4 - section 3 (18 tables) and section 1.3
   (semantic constraints SC1-SC15).
   Target: MySQL 8.0.16 or later (CHECK constraints are enforced from 8.0.16).
   Tested on MySQL 8.4.
   Run order (file-name order; each file has one owner):
              01_schema (Duc) -> 02a_trigger_sc8 (Duc, 2.2.1) -> 02b_trigger_xp (Phuc, 2.2.2)
              -> 03_users_crud (Dat, 2.1) -> 04a_search_users (Duy, 2.3a)
              -> 04b_leaderboard (Hung, 2.3b) -> 05a_fn_streak (Duy, 2.4a)
              -> 05b_fn_progress (Hung, 2.4b) -> 06_seed (Phuc) -> 07_demo (Duc).
              The seed runs after the triggers so XP is filled in and SC8 is checked.
   How to run: DBeaver: open the file, Execute SQL Script (Alt+X).
               CLI:     mysql -u root -p --default-character-set=utf8mb4 < 01_schema.sql
   WARNING: this script DROPS and recreates the DuolingoDB database.

   -------------------------------------------------------------------------
   Changes from the Assignment 1 mapping
   * USER is named USERS (USER is an SQL keyword; USERS also reads better).
   * LEARNER gets a stored TotalXP column (default 0). Assignment 1 left it
     derived; part 2.2.2 needs a trigger that keeps a stored value updated.
   * ASSIGNMENT_SUBMISSION references CLASSROOM_ENROLLMENT(LearnerID,
     ClassroomID) instead of LEARNER directly. That single foreign key
     enforces SC15 "only classroom members can submit" without a trigger,
     and still guarantees that LearnerID is a learner.
   * TotalLearners (COURSE) and StudentCount (CLASSROOM) stay derived: count
     COURSE_ENROLLMENT / CLASSROOM_ENROLLMENT rows when needed, so the
     SC9 / SC13 "must equal the count" rules can never go stale.

   Conventions for every script
   * Wrap every procedure, function and trigger in  DELIMITER $$ ... $$
     and switch back with  DELIMITER ;  (see the trigger section below).
   * Write table names exactly as here (UPPER_SNAKE). MySQL in Docker/Linux
     is case-sensitive for table names: USERS works, users does not.
   * Text is VARCHAR / TEXT. The database is utf8mb4, so Vietnamese just works.
   * Raise errors with
         SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 50101;
     MESSAGE_TEXT must be a variable or a literal, at most 128 characters.
   * Error numbers (MYSQL_ERRNO):
       51SSn  rules in this file (SS = SC number, n = rule): 51031 = SC3 rule 1
              51001 / 51002 = user role (specialization) rules
       501nn  2.1 user procedures      502nn  2.2 triggers
       503nn  2.3 query procedures     504nn  2.4 functions (MySQL functions can SIGNAL)
   * Declare functions READS SQL DATA. Binary logging is on by default, and
     CREATE FUNCTION without it fails with error 1418.
   * MySQL triggers run once per row (FOR EACH ROW) and use NEW / OLD.
     A trigger can't change the table it belongs to (error 1442), and rows
     removed by ON DELETE CASCADE do NOT fire their table's triggers.
   * "Not in the future" checks use the server clock. In Docker, start MySQL
     with -e TZ=Asia/Ho_Chi_Minh.

   Where each Assignment 1 rule is enforced
   SC1   USERS checks (username, email, SHA-256 hash, names);
         JoinDate <= today: trg_USERS_BeforeInsert / trg_USERS_BeforeUpdate
   SC2   LEARNER checks
   SC3   USER_FOLLOWS key + CK_USER_FOLLOWS_NotSelf; dates: rule_FollowDates
         (trg_USER_FOLLOWS_*); a later JoinDate: trg_USERS_BeforeUpdate
   SC4   rule_ClassroomJoin (trg_CLASSROOM_ENROLLMENT_*), trg_CLASSROOM_BeforeUpdate
   SC5   COURSE checks + UQ_COURSE_Title
   SC6   UNIT / LESSON checks + UQ_LESSON_OrderInUnit; trg_UNIT_*: a new unit
         gets the next number, only the last unit can be deleted, numbers can't change
   SC7   rule_LessonPrerequisite (trg_LESSON_*)
   SC8   one-row parts: LESSON_COMPLETION checks (XP, accuracy).
         Enrolment, prerequisite and "not in the future": 02a_trigger_sc8.sql (part 2.2.1).
   SC9   CourseXP and TotalXP: 02b_trigger_xp.sql (part 2.2.2). TotalLearners: counted when read.
   SC10  LEAGUE checks, LEARNER checks + UQ_LEARNER_LeagueRank, rule_LeagueRank
         (rank <= learners in the league), sp_RefreshLeagueRanks (rank by WeeklyXP).
         "WeeklyXP = XP earned that week": keep it in step in 02b_trigger_xp.sql.
   SC11  SHOP_ITEM / ITEM_PURCHASE checks, trg_ITEM_PURCHASE_BeforeInsert (price,
         balance, deduct gems), trg_ITEM_PURCHASE_BeforeUpdate (no edits)
   SC12  SUBSCRIPTION checks + UQ_SUBSCRIPTION_Learner (renewal updates the one row);
         Active only inside its period: rule_SubscriptionActive. Nothing fires when
         EndDate passes, so run the expiry UPDATE at the end of this file before
         reading statuses.
   SC13  CLASSROOM checks + UQ_CLASSROOM_Code; rule_ClassroomJoin (date rules +
         automatic course enrolment); trg_USERS_BeforeUpdate.
         "Private classrooms need the code" belongs in the join procedure: the
         code a learner types is not stored anywhere. StudentCount: counted when read.
   SC14  ASSIGNMENT / ASSIGNMENT_EXERCISE_TYPE checks, trg_ASSIGNMENT_EXERCISE_TYPE_*
   SC15  FK_ASSIGNMENT_SUBMISSION_MEMBER + ASSIGNMENT_SUBMISSION checks.
         "Only the managing instructor may mark Reviewed" belongs in the review
         procedure: the table does not record who is acting.
   USER specialization (total, overlapping): trg_LEARNER_KeepRole and
         trg_INSTRUCTOR_KeepRole stop a user losing their last role.
         sp_InsertUser creates the role row in the same transaction.

   Notes for the other scripts
   * 2.1 users: insert USERS + LEARNER and/or INSTRUCTOR rows in one
     transaction. To delete a user, first delete their USER_FOLLOWS rows in
     both directions (those FKs can't cascade: MySQL forbids a CHECK on
     cascading columns, and CK_USER_FOLLOWS_NotSelf needs them). LEARNER,
     INSTRUCTOR and the learner's records then cascade. A user who still
     manages a classroom can't be deleted. After deleting a learner who was
     in a league, CALL sp_RefreshLeagueRanks(<their LeagueID>).
   * 2.2: put your triggers in 02a_trigger_sc8.sql / 02b_trigger_xp.sql. MySQL allows several triggers
     for the same table and event. Cascaded deletes don't fire triggers, so
     deleting a user won't run your LESSON_COMPLETION delete trigger.
   * 2.2.2: maintain COURSE_ENROLLMENT.CourseXP first, then LEARNER.TotalXP
     (and WeeklyXP, then CALL sp_RefreshLeagueRanks).
   * Seed data:
     - PasswordHash = SHA2('<text>', 256)
     - insert the units of a course in order 1, 2, 3 ...
     - set LeagueID + WeeklyXP, leave CurrentRank NULL, then
       CALL sp_RefreshLeagueRanks(NULL) to rank every league
     - a purchase must have GemsSpent = Quantity x GemCost; it deducts gems
     - joining a classroom enrols the learner in its course automatically
     - insert an assignment and its exercise types together
     - base dates on CURDATE() / NOW() so Active subscriptions and the
       "not in the future" checks still hold on presentation day
   ========================================================================= */

DROP DATABASE IF EXISTS DuolingoDB;
-- utf8mb4 stores Vietnamese. _as_ci = case-insensitive, accent-sensitive:
-- 'Linh@Mail.com' and 'linh@mail.com' count as the same email.
CREATE DATABASE DuolingoDB CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_as_ci;
USE DuolingoDB;


/* =========================================================================
   Users: superclass and subclasses (A1 section 3.1)
   ========================================================================= */

CREATE TABLE USERS (
    UserID       INT          NOT NULL AUTO_INCREMENT,
    Username     VARCHAR(30)  NOT NULL,
    Email        VARCHAR(254) NOT NULL,
    PasswordHash VARCHAR(64)  NOT NULL,
    JoinDate     DATE         NOT NULL DEFAULT (CURRENT_DATE),
    FirstName    VARCHAR(50)  NOT NULL,
    LastName     VARCHAR(50)  NOT NULL,

    CONSTRAINT PK_USERS PRIMARY KEY (UserID),
    CONSTRAINT UQ_USERS_Username UNIQUE (Username),
    CONSTRAINT UQ_USERS_Email UNIQUE (Email),
    -- SC1: no spaces. 3-30 characters: letters, digits, dot, underscore.
    CONSTRAINT CK_USERS_Username CHECK (REGEXP_LIKE(Username, '^[A-Za-z0-9._]{3,30}$', 'c')),
    -- SC1: name@domain.tld, exactly one @, no spaces or unusual characters
    CONSTRAINT CK_USERS_Email CHECK (
        REGEXP_LIKE(Email, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+([.][A-Za-z0-9-]+)+$')
        AND Email NOT LIKE '%..%'
        AND Email NOT LIKE '.%'
        AND Email NOT LIKE '%.@%'),
    -- SC1: never plaintext. Only a SHA-256 hash fits: exactly 64 hex digits.
    CONSTRAINT CK_USERS_PasswordHash CHECK (REGEXP_LIKE(PasswordHash, '^[0-9A-Fa-f]{64}$')),
    CONSTRAINT CK_USERS_FirstName CHECK (CHAR_LENGTH(TRIM(FirstName)) > 0),
    CONSTRAINT CK_USERS_LastName CHECK (CHAR_LENGTH(TRIM(LastName)) > 0)
    -- SC1 "JoinDate <= today" is a trigger: MySQL CHECKs can't use CURDATE().
);

-- A weekly leaderboard instance (A1 section 3.2). Created here because LEARNER references it.
CREATE TABLE LEAGUE (
    LeagueID       INT         NOT NULL AUTO_INCREMENT,
    TierName       VARCHAR(20) NOT NULL,
    TierOrder      INT         NOT NULL,
    WeekStartDate  DATE        NOT NULL,
    WeekEndDate    DATE        NOT NULL,
    MinXPToPromote INT         NOT NULL,

    CONSTRAINT PK_LEAGUE PRIMARY KEY (LeagueID),
    CONSTRAINT CK_LEAGUE_TierName CHECK (TierName IN (
        'Bronze', 'Silver', 'Gold', 'Sapphire', 'Ruby',
        'Emerald', 'Amethyst', 'Pearl', 'Obsidian', 'Diamond')),
    -- SC10: TierOrder is positive and the same tier always has the same order
    CONSTRAINT CK_LEAGUE_TierOrder CHECK (TierOrder = CASE TierName
        WHEN 'Bronze'   THEN 1  WHEN 'Silver'   THEN 2  WHEN 'Gold'     THEN 3
        WHEN 'Sapphire' THEN 4  WHEN 'Ruby'     THEN 5  WHEN 'Emerald'  THEN 6
        WHEN 'Amethyst' THEN 7  WHEN 'Pearl'    THEN 8  WHEN 'Obsidian' THEN 9
        WHEN 'Diamond'  THEN 10 END),
    -- SC10: exactly one week, both days included (e.g. Monday to Sunday)
    CONSTRAINT CK_LEAGUE_Week CHECK (WeekEndDate = DATE_ADD(WeekStartDate, INTERVAL 6 DAY)),
    CONSTRAINT CK_LEAGUE_MinXP CHECK (MinXPToPromote >= 0)
);

CREATE TABLE LEARNER (
    UserID        INT NOT NULL,
    GemsBalance   INT NOT NULL DEFAULT 0,
    HeartsCount   INT NOT NULL DEFAULT 5,
    CurrentStreak INT NOT NULL DEFAULT 0,
    DailyGoalXP   INT NOT NULL DEFAULT 20,
    -- Derived (SC9): sum of the learner's EarnedXP. Kept up to date by the 2.2.2 triggers.
    TotalXP       INT NOT NULL DEFAULT 0,
    -- COMPETES_IN (1:N) merged here. All three are NULL for unranked learners.
    LeagueID      INT NULL,
    WeeklyXP      INT NULL,
    CurrentRank   INT NULL,     -- set by sp_RefreshLeagueRanks

    CONSTRAINT PK_LEARNER PRIMARY KEY (UserID),
    CONSTRAINT FK_LEARNER_USERS FOREIGN KEY (UserID) REFERENCES USERS (UserID) ON DELETE CASCADE,
    CONSTRAINT FK_LEARNER_LEAGUE FOREIGN KEY (LeagueID) REFERENCES LEAGUE (LeagueID),
    -- SC10: a rank appears at most once per league (NULLs don't clash)
    CONSTRAINT UQ_LEARNER_LeagueRank UNIQUE (LeagueID, CurrentRank),
    -- SC2
    CONSTRAINT CK_LEARNER_Gems CHECK (GemsBalance >= 0),
    CONSTRAINT CK_LEARNER_Hearts CHECK (HeartsCount BETWEEN 0 AND 5),
    CONSTRAINT CK_LEARNER_Streak CHECK (CurrentStreak >= 0),
    CONSTRAINT CK_LEARNER_DailyGoal CHECK (DailyGoalXP IN (10, 20, 30, 50)),
    CONSTRAINT CK_LEARNER_TotalXP CHECK (TotalXP >= 0),
    -- SC10
    CONSTRAINT CK_LEARNER_WeeklyXP CHECK (WeeklyXP IS NULL OR WeeklyXP >= 0),
    CONSTRAINT CK_LEARNER_Rank CHECK (CurrentRank IS NULL OR CurrentRank > 0),
    -- Unranked learners have no league data; league members always have WeeklyXP.
    CONSTRAINT CK_LEARNER_LeagueColumns CHECK (
        (LeagueID IS NULL AND WeeklyXP IS NULL AND CurrentRank IS NULL)
        OR (LeagueID IS NOT NULL AND WeeklyXP IS NOT NULL))
);

CREATE TABLE INSTRUCTOR (
    UserID         INT           NOT NULL,
    SchoolName     VARCHAR(150)  NOT NULL,
    Department     VARCHAR(100)  NULL,
    TeacherBio     VARCHAR(1000) NULL,
    VerifiedStatus BOOLEAN       NOT NULL DEFAULT FALSE,

    CONSTRAINT PK_INSTRUCTOR PRIMARY KEY (UserID),
    CONSTRAINT FK_INSTRUCTOR_USERS FOREIGN KEY (UserID) REFERENCES USERS (UserID) ON DELETE CASCADE,
    CONSTRAINT CK_INSTRUCTOR_School CHECK (CHAR_LENGTH(TRIM(SchoolName)) > 0),
    -- Optional fields: NULL when missing, never an empty string
    CONSTRAINT CK_INSTRUCTOR_Department CHECK (Department IS NULL OR CHAR_LENGTH(TRIM(Department)) > 0),
    CONSTRAINT CK_INSTRUCTOR_Bio CHECK (TeacherBio IS NULL OR CHAR_LENGTH(TRIM(TeacherBio)) > 0),
    CONSTRAINT CK_INSTRUCTOR_Verified CHECK (VerifiedStatus IN (0, 1))
);

-- FOLLOWS, recursive M:N on USERS (A1 section 3.4)
CREATE TABLE USER_FOLLOWS (
    FollowerID   INT  NOT NULL,
    FolloweeID   INT  NOT NULL,
    FollowedDate DATE NOT NULL DEFAULT (CURRENT_DATE),

    -- SC3: a pair of users appears at most once
    CONSTRAINT PK_USER_FOLLOWS PRIMARY KEY (FollowerID, FolloweeID),
    -- No ON DELETE CASCADE: MySQL forbids a CHECK on columns that cascade, and
    -- the SC3 check below needs both. sp_DeleteUser removes follow rows first.
    CONSTRAINT FK_USER_FOLLOWS_Follower FOREIGN KEY (FollowerID) REFERENCES USERS (UserID),
    CONSTRAINT FK_USER_FOLLOWS_Followee FOREIGN KEY (FolloweeID) REFERENCES USERS (UserID),
    -- SC3: nobody follows themselves
    CONSTRAINT CK_USER_FOLLOWS_NotSelf CHECK (FollowerID <> FolloweeID)
);


/* =========================================================================
   Course content (A1 sections 3.2 and 3.3)
   ========================================================================= */

CREATE TABLE COURSE (
    CourseID       INT          NOT NULL AUTO_INCREMENT,
    Title          VARCHAR(100) NOT NULL,
    SourceLanguage VARCHAR(50)  NOT NULL,   -- language the course is taught in
    TargetLanguage VARCHAR(50)  NOT NULL,   -- language being learned; for Math/Music/Chess, the subject
    Category       VARCHAR(20)  NOT NULL DEFAULT 'Language',

    CONSTRAINT PK_COURSE PRIMARY KEY (CourseID),
    CONSTRAINT UQ_COURSE_Title UNIQUE (Title),                                     -- SC5
    CONSTRAINT CK_COURSE_Title CHECK (CHAR_LENGTH(TRIM(Title)) > 0),
    CONSTRAINT CK_COURSE_Languages CHECK (CHAR_LENGTH(TRIM(SourceLanguage)) > 0 AND CHAR_LENGTH(TRIM(TargetLanguage)) > 0),
    CONSTRAINT CK_COURSE_DifferentLanguages CHECK (SourceLanguage <> TargetLanguage), -- SC5
    CONSTRAINT CK_COURSE_Category CHECK (Category IN ('Language', 'Math', 'Music', 'Chess'))
);

-- Weak entity: identified by its course + UnitNumber
CREATE TABLE UNIT (
    CourseID          INT          NOT NULL,
    UnitNumber        INT          NOT NULL,
    UnitTitle         VARCHAR(100) NOT NULL,
    LearningObjective VARCHAR(500) NOT NULL,
    GuidebookText     TEXT         NULL,

    CONSTRAINT PK_UNIT PRIMARY KEY (CourseID, UnitNumber),
    CONSTRAINT FK_UNIT_COURSE FOREIGN KEY (CourseID) REFERENCES COURSE (CourseID) ON DELETE CASCADE,
    CONSTRAINT CK_UNIT_Number CHECK (UnitNumber > 0),                               -- SC6
    CONSTRAINT CK_UNIT_Title CHECK (CHAR_LENGTH(TRIM(UnitTitle)) > 0),
    CONSTRAINT CK_UNIT_Objective CHECK (CHAR_LENGTH(TRIM(LearningObjective)) > 0),
    CONSTRAINT CK_UNIT_Guidebook CHECK (GuidebookText IS NULL OR CHAR_LENGTH(TRIM(GuidebookText)) > 0)
);

CREATE TABLE LESSON (
    LessonID             INT          NOT NULL AUTO_INCREMENT,
    Title                VARCHAR(100) NOT NULL,
    LessonOrder          INT          NOT NULL,
    BaseXPReward         INT          NOT NULL DEFAULT 10,
    LessonType           VARCHAR(20)  NOT NULL DEFAULT 'Standard',
    -- CONTAINS_LESSON (1:N) merged here
    CourseID             INT          NOT NULL,
    UnitNumber           INT          NOT NULL,
    -- PREREQUISITE_OF (recursive 1:N): at most one prerequisite per lesson
    PrerequisiteLessonID INT          NULL,

    CONSTRAINT PK_LESSON PRIMARY KEY (LessonID),
    -- No cascade: a unit that still has lessons can't be deleted
    CONSTRAINT FK_LESSON_UNIT FOREIGN KEY (CourseID, UnitNumber) REFERENCES UNIT (CourseID, UnitNumber),
    -- No cascade: a lesson that is someone's prerequisite can't be deleted
    CONSTRAINT FK_LESSON_Prerequisite FOREIGN KEY (PrerequisiteLessonID) REFERENCES LESSON (LessonID),
    CONSTRAINT UQ_LESSON_OrderInUnit UNIQUE (CourseID, UnitNumber, LessonOrder),    -- SC6
    CONSTRAINT CK_LESSON_Title CHECK (CHAR_LENGTH(TRIM(Title)) > 0),
    CONSTRAINT CK_LESSON_Order CHECK (LessonOrder > 0),                             -- SC6
    CONSTRAINT CK_LESSON_BaseXP CHECK (BaseXPReward > 0),                           -- SC6
    CONSTRAINT CK_LESSON_Type CHECK (LessonType IN ('Standard', 'Practice', 'Story', 'Review'))
    -- SC7 "not its own prerequisite" is in rule_LessonPrerequisite:
    -- MySQL CHECKs can't refer to an AUTO_INCREMENT column.
);


/* =========================================================================
   Shop and subscriptions (A1 sections 3.2 and 3.4)
   ========================================================================= */

CREATE TABLE SHOP_ITEM (
    ItemID        INT          NOT NULL AUTO_INCREMENT,
    ItemName      VARCHAR(100) NOT NULL,
    Category      VARCHAR(20)  NOT NULL,
    GemCost       INT          NOT NULL,
    MaxEquipLimit INT          NOT NULL DEFAULT 0,   -- 0 = not equippable

    CONSTRAINT PK_SHOP_ITEM PRIMARY KEY (ItemID),
    CONSTRAINT UQ_SHOP_ITEM_Name UNIQUE (ItemName),
    CONSTRAINT CK_SHOP_ITEM_Name CHECK (CHAR_LENGTH(TRIM(ItemName)) > 0),
    CONSTRAINT CK_SHOP_ITEM_Category CHECK (Category IN ('Power-up', 'Boost', 'Hearts', 'Outfit')),
    CONSTRAINT CK_SHOP_ITEM_GemCost CHECK (GemCost >= 0),                           -- SC11
    CONSTRAINT CK_SHOP_ITEM_MaxEquip CHECK (MaxEquipLimit >= 0)                     -- SC11
);

-- PURCHASES (M:N). PurchaseDate is part of the key so the same item can be bought again later.
CREATE TABLE ITEM_PURCHASE (
    LearnerID    INT      NOT NULL,
    ItemID       INT      NOT NULL,
    PurchaseDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Quantity     INT      NOT NULL DEFAULT 1,
    GemsSpent    INT      NOT NULL,

    CONSTRAINT PK_ITEM_PURCHASE PRIMARY KEY (LearnerID, ItemID, PurchaseDate),
    CONSTRAINT FK_ITEM_PURCHASE_LEARNER FOREIGN KEY (LearnerID) REFERENCES LEARNER (UserID) ON DELETE CASCADE,
    CONSTRAINT FK_ITEM_PURCHASE_ITEM FOREIGN KEY (ItemID) REFERENCES SHOP_ITEM (ItemID),
    CONSTRAINT CK_ITEM_PURCHASE_Qty CHECK (Quantity >= 1),                          -- SC11
    CONSTRAINT CK_ITEM_PURCHASE_Gems CHECK (GemsSpent >= 0)
);

-- The learner's current Super subscription only; renewal updates this row.
CREATE TABLE SUBSCRIPTION (
    SubscriptionID INT           NOT NULL AUTO_INCREMENT,
    LearnerID      INT           NOT NULL,
    PlanType       VARCHAR(20)   NOT NULL,
    Price          DECIMAL(10,2) NOT NULL,
    StartDate      DATE          NOT NULL,
    EndDate        DATE          NOT NULL,
    Status         VARCHAR(10)   NOT NULL DEFAULT 'Active',

    CONSTRAINT PK_SUBSCRIPTION PRIMARY KEY (SubscriptionID),
    CONSTRAINT UQ_SUBSCRIPTION_Learner UNIQUE (LearnerID),      -- SUBSCRIBES is 1:1
    CONSTRAINT FK_SUBSCRIPTION_LEARNER FOREIGN KEY (LearnerID) REFERENCES LEARNER (UserID) ON DELETE CASCADE,
    CONSTRAINT CK_SUBSCRIPTION_Plan CHECK (PlanType IN ('Monthly', 'Annual', 'Family')),
    -- SC12
    CONSTRAINT CK_SUBSCRIPTION_Price CHECK (Price >= 0),
    CONSTRAINT CK_SUBSCRIPTION_Period CHECK (EndDate > StartDate),
    CONSTRAINT CK_SUBSCRIPTION_Status CHECK (Status IN ('Active', 'Expired', 'Cancelled'))
    -- SC12 "Active only while today is inside the period" is rule_SubscriptionActive.
);


/* =========================================================================
   Learning records (A1 section 3.4)
   ========================================================================= */

-- ENROLLS_IN (M:N)
CREATE TABLE COURSE_ENROLLMENT (
    LearnerID    INT  NOT NULL,
    CourseID     INT  NOT NULL,
    EnrolledDate DATE NOT NULL DEFAULT (CURRENT_DATE),
    -- Derived (SC9): sum of EarnedXP for this course. Kept up to date by the 2.2.2 triggers.
    CourseXP     INT  NOT NULL DEFAULT 0,

    CONSTRAINT PK_COURSE_ENROLLMENT PRIMARY KEY (LearnerID, CourseID),
    CONSTRAINT FK_COURSE_ENROLLMENT_LEARNER FOREIGN KEY (LearnerID) REFERENCES LEARNER (UserID) ON DELETE CASCADE,
    -- No cascade: a course with enrolled learners can't be deleted
    CONSTRAINT FK_COURSE_ENROLLMENT_COURSE FOREIGN KEY (CourseID) REFERENCES COURSE (CourseID),
    CONSTRAINT CK_COURSE_ENROLLMENT_XP CHECK (CourseXP >= 0)
);

-- COMPLETES (M:N). One row per learner and lesson: completing again updates it (SC8).
CREATE TABLE LESSON_COMPLETION (
    LearnerID   INT          NOT NULL,
    LessonID    INT          NOT NULL,
    CompletedAt DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    EarnedXP    INT          NOT NULL,
    Accuracy    DECIMAL(5,2) NOT NULL,    -- percent

    CONSTRAINT PK_LESSON_COMPLETION PRIMARY KEY (LearnerID, LessonID),
    CONSTRAINT FK_LESSON_COMPLETION_LEARNER FOREIGN KEY (LearnerID) REFERENCES LEARNER (UserID) ON DELETE CASCADE,
    -- No cascade: a lesson that learners completed can't be deleted (it would erase their XP)
    CONSTRAINT FK_LESSON_COMPLETION_LESSON FOREIGN KEY (LessonID) REFERENCES LESSON (LessonID),
    -- SC8, one-row parts
    CONSTRAINT CK_LESSON_COMPLETION_XP CHECK (EarnedXP >= 0),
    CONSTRAINT CK_LESSON_COMPLETION_Accuracy CHECK (Accuracy BETWEEN 0 AND 100)
);


/* =========================================================================
   Classrooms and assignments (A1 sections 3.2 - 3.5)
   ========================================================================= */

-- MANAGES_CLASS and TEACHES_COURSE (both 1:N) merged here
CREATE TABLE CLASSROOM (
    ClassroomID    INT          NOT NULL AUTO_INCREMENT,
    ClassName      VARCHAR(100) NOT NULL,
    ClassCode      VARCHAR(10)  NOT NULL,
    PrivacySetting VARCHAR(10)  NOT NULL DEFAULT 'Private',
    InstructorID   INT          NOT NULL,
    CourseID       INT          NOT NULL,

    CONSTRAINT PK_CLASSROOM PRIMARY KEY (ClassroomID),
    CONSTRAINT UQ_CLASSROOM_Code UNIQUE (ClassCode),                                -- SC13
    -- No cascade: an instructor who manages classrooms can't be deleted
    CONSTRAINT FK_CLASSROOM_INSTRUCTOR FOREIGN KEY (InstructorID) REFERENCES INSTRUCTOR (UserID),
    CONSTRAINT FK_CLASSROOM_COURSE FOREIGN KEY (CourseID) REFERENCES COURSE (CourseID),
    CONSTRAINT CK_CLASSROOM_Name CHECK (CHAR_LENGTH(TRIM(ClassName)) > 0),
    -- Join code: 6-10 capital letters or digits ('c' = case-sensitive match)
    CONSTRAINT CK_CLASSROOM_Code CHECK (REGEXP_LIKE(ClassCode, '^[A-Z0-9]{6,10}$', 'c')),
    CONSTRAINT CK_CLASSROOM_Privacy CHECK (PrivacySetting IN ('Public', 'Private'))  -- SC13
);

-- JOINS_CLASS (M:N)
CREATE TABLE CLASSROOM_ENROLLMENT (
    LearnerID   INT  NOT NULL,
    ClassroomID INT  NOT NULL,
    JoinedDate  DATE NOT NULL DEFAULT (CURRENT_DATE),

    CONSTRAINT PK_CLASSROOM_ENROLLMENT PRIMARY KEY (LearnerID, ClassroomID),
    CONSTRAINT FK_CLASSROOM_ENROLLMENT_LEARNER FOREIGN KEY (LearnerID) REFERENCES LEARNER (UserID) ON DELETE CASCADE,
    CONSTRAINT FK_CLASSROOM_ENROLLMENT_CLASSROOM FOREIGN KEY (ClassroomID) REFERENCES CLASSROOM (ClassroomID) ON DELETE CASCADE
);

-- Weak entity: identified by its classroom + AssignmentNo. Schedule is flattened to StartDate, DueDate.
CREATE TABLE ASSIGNMENT (
    ClassroomID     INT          NOT NULL,
    AssignmentNo    INT          NOT NULL,
    AssignmentTitle VARCHAR(150) NOT NULL,
    TargetXP        INT          NOT NULL,
    StartDate       DATE         NOT NULL,
    DueDate         DATE         NOT NULL,

    CONSTRAINT PK_ASSIGNMENT PRIMARY KEY (ClassroomID, AssignmentNo),               -- SC14: unique per classroom
    CONSTRAINT FK_ASSIGNMENT_CLASSROOM FOREIGN KEY (ClassroomID) REFERENCES CLASSROOM (ClassroomID) ON DELETE CASCADE,
    -- SC14
    CONSTRAINT CK_ASSIGNMENT_No CHECK (AssignmentNo > 0),
    CONSTRAINT CK_ASSIGNMENT_Title CHECK (CHAR_LENGTH(TRIM(AssignmentTitle)) > 0),
    CONSTRAINT CK_ASSIGNMENT_TargetXP CHECK (TargetXP > 0),
    CONSTRAINT CK_ASSIGNMENT_Schedule CHECK (DueDate >= StartDate)
);

-- Multivalued attribute {ExerciseTypes} of ASSIGNMENT (A1 section 3.5)
CREATE TABLE ASSIGNMENT_EXERCISE_TYPE (
    ClassroomID  INT         NOT NULL,
    AssignmentNo INT         NOT NULL,
    ExerciseType VARCHAR(30) NOT NULL,

    CONSTRAINT PK_ASSIGNMENT_EXERCISE_TYPE PRIMARY KEY (ClassroomID, AssignmentNo, ExerciseType),
    CONSTRAINT FK_ASSIGNMENT_EXERCISE_TYPE_ASSIGNMENT FOREIGN KEY (ClassroomID, AssignmentNo)
        REFERENCES ASSIGNMENT (ClassroomID, AssignmentNo) ON DELETE CASCADE,
    -- SC14: only exercise types the platform supports
    CONSTRAINT CK_ASSIGNMENT_EXERCISE_TYPE_Value CHECK (ExerciseType IN (
        'Translation', 'Listening', 'Speaking', 'Reading', 'Matching', 'Fill in the Blank'))
);

-- SUBMITS (M:N)
CREATE TABLE ASSIGNMENT_SUBMISSION (
    LearnerID     INT          NOT NULL,
    ClassroomID   INT          NOT NULL,
    AssignmentNo  INT          NOT NULL,
    Status        VARCHAR(15)  NOT NULL DEFAULT 'Not Started',
    TimeSpent     INT          NOT NULL DEFAULT 0,   -- minutes
    AccuracyScore DECIMAL(5,2) NULL,                 -- percent, recorded on submission

    -- SC15: one row per learner and assignment
    CONSTRAINT PK_ASSIGNMENT_SUBMISSION PRIMARY KEY (LearnerID, ClassroomID, AssignmentNo),
    -- SC15: only a member of the classroom can submit. Leaving the classroom removes the submissions.
    CONSTRAINT FK_ASSIGNMENT_SUBMISSION_MEMBER FOREIGN KEY (LearnerID, ClassroomID)
        REFERENCES CLASSROOM_ENROLLMENT (LearnerID, ClassroomID) ON DELETE CASCADE,
    -- No cascade: an assignment - or its whole classroom - can't be deleted while
    -- it has submissions. Remove the submissions first.
    CONSTRAINT FK_ASSIGNMENT_SUBMISSION_ASSIGNMENT FOREIGN KEY (ClassroomID, AssignmentNo)
        REFERENCES ASSIGNMENT (ClassroomID, AssignmentNo),
    -- SC15
    CONSTRAINT CK_ASSIGNMENT_SUBMISSION_Status CHECK (Status IN ('Not Started', 'In Progress', 'Submitted', 'Reviewed')),
    CONSTRAINT CK_ASSIGNMENT_SUBMISSION_Time CHECK (TimeSpent >= 0),
    CONSTRAINT CK_ASSIGNMENT_SUBMISSION_Score CHECK (AccuracyScore BETWEEN 0 AND 100),
    -- The score exists once the work is submitted, and not before
    CONSTRAINT CK_ASSIGNMENT_SUBMISSION_ScoreWhenSubmitted CHECK (
        (Status IN ('Not Started', 'In Progress') AND AccuracyScore IS NULL)
        OR (Status IN ('Submitted', 'Reviewed') AND AccuracyScore IS NOT NULL)),
    CONSTRAINT CK_ASSIGNMENT_SUBMISSION_NotStartedNoTime CHECK (Status <> 'Not Started' OR TimeSpent = 0)
);


-- (DELIMITER must come right after a statement, with no comment in between,
-- or the mysql command-line client won't recognise it.)
USE DuolingoDB;
DELIMITER $$

/* =========================================================================
   Rules a CHECK or FOREIGN KEY can't express: they compare several rows or
   tables, or use today's date. A rule needed by both the INSERT and the
   UPDATE trigger lives in one rule_* procedure that both triggers call.
   ========================================================================= */

-- ---------- SC1: JoinDate is not in the future ----------
CREATE TRIGGER trg_USERS_BeforeInsert BEFORE INSERT ON USERS
FOR EACH ROW
BEGIN
    IF NEW.JoinDate > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'JoinDate cannot be in the future (SC1).', MYSQL_ERRNO = 51011;
    END IF;
END$$

-- SC1, plus SC3 and SC13 from the other side: moving a JoinDate later must not
-- leave follows or classroom memberships dated before the account existed.
CREATE TRIGGER trg_USERS_BeforeUpdate BEFORE UPDATE ON USERS
FOR EACH ROW
BEGIN
    DECLARE msg VARCHAR(128);
    DECLARE d DATE;

    IF NEW.JoinDate > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'JoinDate cannot be in the future (SC1).', MYSQL_ERRNO = 51011;
    END IF;

    IF NEW.JoinDate > OLD.JoinDate THEN
        SELECT MIN(FollowedDate) INTO d FROM USER_FOLLOWS
        WHERE FollowerID = NEW.UserID OR FolloweeID = NEW.UserID;
        IF d < NEW.JoinDate THEN
            SET msg = LEFT(CONCAT('JoinDate of "', NEW.Username, '" cannot be ', NEW.JoinDate,
                ': the user has a follow connection dated ', d, ' (SC3).'), 128);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51032;
        END IF;

        SELECT MIN(JoinedDate) INTO d FROM CLASSROOM_ENROLLMENT WHERE LearnerID = NEW.UserID;
        IF d < NEW.JoinDate THEN
            SET msg = LEFT(CONCAT('JoinDate of "', NEW.Username, '" cannot be ', NEW.JoinDate,
                ': the user joined a classroom on ', d, ' (SC13).'), 128);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51132;
        END IF;
    END IF;
END$$

-- ---------- User specialization is total: a user keeps at least one role ----------
-- Deleting the whole user cascades without firing these, so only removing a
-- single role row is checked.
CREATE TRIGGER trg_LEARNER_KeepRole AFTER DELETE ON LEARNER
FOR EACH ROW
BEGIN
    DECLARE msg VARCHAR(128);
    DECLARE uname VARCHAR(30);
    SELECT Username INTO uname FROM USERS WHERE UserID = OLD.UserID;
    IF uname IS NOT NULL AND NOT EXISTS (SELECT 1 FROM INSTRUCTOR WHERE UserID = OLD.UserID) THEN
        SET msg = LEFT(CONCAT('User "', uname, '" would be left with no role. ',
            'Add the Instructor role first, or delete the user.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51001;
    END IF;
END$$

CREATE TRIGGER trg_INSTRUCTOR_KeepRole AFTER DELETE ON INSTRUCTOR
FOR EACH ROW
BEGIN
    DECLARE msg VARCHAR(128);
    DECLARE uname VARCHAR(30);
    SELECT Username INTO uname FROM USERS WHERE UserID = OLD.UserID;
    IF uname IS NOT NULL AND NOT EXISTS (SELECT 1 FROM LEARNER WHERE UserID = OLD.UserID) THEN
        SET msg = LEFT(CONCAT('User "', uname, '" would be left with no role. ',
            'Add the Learner role first, or delete the user.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51002;
    END IF;
END$$

-- ---------- SC3: a follow starts after both accounts exist, and not in the future ----------
CREATE PROCEDURE rule_FollowDates(IN p_follower INT, IN p_followee INT, IN p_date DATE)
BEGIN
    DECLARE msg VARCHAR(128);
    DECLARE uname VARCHAR(30);
    DECLARE ujoin DATE;

    IF p_date > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A follow date cannot be in the future (SC3).', MYSQL_ERRNO = 51033;
    END IF;

    SELECT Username, JoinDate INTO uname, ujoin FROM USERS
    WHERE UserID IN (p_follower, p_followee) AND JoinDate > p_date
    ORDER BY JoinDate DESC LIMIT 1;
    IF uname IS NOT NULL THEN
        SET msg = LEFT(CONCAT('Follow date ', p_date, ' is before "', uname, '" joined on ', ujoin,
            '. Both accounts must exist first (SC3).'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51031;
    END IF;
END$$

CREATE TRIGGER trg_USER_FOLLOWS_BeforeInsert BEFORE INSERT ON USER_FOLLOWS
FOR EACH ROW CALL rule_FollowDates(NEW.FollowerID, NEW.FolloweeID, NEW.FollowedDate)$$

CREATE TRIGGER trg_USER_FOLLOWS_BeforeUpdate BEFORE UPDATE ON USER_FOLLOWS
FOR EACH ROW CALL rule_FollowDates(NEW.FollowerID, NEW.FolloweeID, NEW.FollowedDate)$$

-- ---------- SC4 + SC13 when a learner joins a classroom ----------
CREATE PROCEDURE rule_ClassroomJoin(IN p_learner INT, IN p_classroom INT, IN p_joined DATE)
BEGIN
    DECLARE msg VARCHAR(128);
    DECLARE v_instructor INT;
    DECLARE v_course INT;
    DECLARE v_class VARCHAR(100);
    DECLARE v_uname VARCHAR(30);
    DECLARE v_join DATE;

    SELECT InstructorID, CourseID, ClassName INTO v_instructor, v_course, v_class
    FROM CLASSROOM WHERE ClassroomID = p_classroom;
    SELECT Username, JoinDate INTO v_uname, v_join FROM USERS WHERE UserID = p_learner;

    -- SC4: the classroom's own instructor can't join it as a learner
    IF v_instructor = p_learner THEN
        SET msg = LEFT(CONCAT('"', v_uname, '" manages classroom "', v_class,
            '" and cannot also join it as a learner (SC4).'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51041;
    END IF;

    -- SC13: nobody joins a classroom before their account existed, or in the future
    IF p_joined < v_join THEN
        SET msg = LEFT(CONCAT('"', v_uname, '" cannot join a classroom on ', p_joined,
            ', before the account was created on ', v_join, ' (SC13).'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51131;
    END IF;
    IF p_joined > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'JoinedDate cannot be in the future (SC13).', MYSQL_ERRNO = 51133;
    END IF;

    -- SC13: joining enrols the learner in the classroom's course if they aren't enrolled yet
    IF v_course IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM COURSE_ENROLLMENT WHERE LearnerID = p_learner AND CourseID = v_course) THEN
        INSERT INTO COURSE_ENROLLMENT (LearnerID, CourseID, EnrolledDate)
        VALUES (p_learner, v_course, p_joined);
    END IF;
END$$

CREATE TRIGGER trg_CLASSROOM_ENROLLMENT_BeforeInsert BEFORE INSERT ON CLASSROOM_ENROLLMENT
FOR EACH ROW CALL rule_ClassroomJoin(NEW.LearnerID, NEW.ClassroomID, NEW.JoinedDate)$$

CREATE TRIGGER trg_CLASSROOM_ENROLLMENT_BeforeUpdate BEFORE UPDATE ON CLASSROOM_ENROLLMENT
FOR EACH ROW CALL rule_ClassroomJoin(NEW.LearnerID, NEW.ClassroomID, NEW.JoinedDate)$$

-- SC4 from the other side: a classroom can't be handed to one of its own learners
CREATE TRIGGER trg_CLASSROOM_BeforeUpdate BEFORE UPDATE ON CLASSROOM
FOR EACH ROW
BEGIN
    DECLARE msg VARCHAR(128);
    IF NEW.InstructorID <> OLD.InstructorID AND EXISTS (
        SELECT 1 FROM CLASSROOM_ENROLLMENT
        WHERE ClassroomID = NEW.ClassroomID AND LearnerID = NEW.InstructorID) THEN
        SET msg = LEFT(CONCAT('"', (SELECT Username FROM USERS WHERE UserID = NEW.InstructorID),
            '" is a learner in classroom "', NEW.ClassName, '" and cannot become its instructor (SC4).'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51042;
    END IF;
END$$

-- ---------- SC6: unit numbers in a course run 1, 2, 3 ... with no gaps ----------
-- Kept true by three simple rules: a new unit takes the next number, only the
-- last unit can be deleted, and unit numbers never change.
CREATE TRIGGER trg_UNIT_BeforeInsert BEFORE INSERT ON UNIT
FOR EACH ROW
BEGIN
    DECLARE msg VARCHAR(128);
    DECLARE n INT;
    SELECT COUNT(*) INTO n FROM UNIT WHERE CourseID = NEW.CourseID;
    IF NEW.UnitNumber <> n + 1 THEN
        SET msg = LEFT(CONCAT('Course ', NEW.CourseID, ' has ', n, ' unit(s), so the next unit must be number ',
            n + 1, ', not ', NEW.UnitNumber, ' (SC6).'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51061;
    END IF;
END$$

-- (Deleting a whole course cascades to its units without firing this.)
CREATE TRIGGER trg_UNIT_BeforeDelete BEFORE DELETE ON UNIT
FOR EACH ROW
BEGIN
    DECLARE msg VARCHAR(128);
    IF EXISTS (SELECT 1 FROM UNIT WHERE CourseID = OLD.CourseID AND UnitNumber > OLD.UnitNumber) THEN
        SET msg = LEFT(CONCAT('Only the last unit of a course can be deleted: unit ', OLD.UnitNumber,
            ' of course ', OLD.CourseID, ' still has later units (SC6).'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51062;
    END IF;
END$$

CREATE TRIGGER trg_UNIT_BeforeUpdate BEFORE UPDATE ON UNIT
FOR EACH ROW
BEGIN
    IF NEW.CourseID <> OLD.CourseID OR NEW.UnitNumber <> OLD.UnitNumber THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Unit numbers cannot change: delete the last unit and add it again (SC6).',
                MYSQL_ERRNO = 51063;
    END IF;
END$$

-- ---------- SC7: a prerequisite is in the same course and comes strictly earlier ----------
-- (lower unit, or same unit with a lower LessonOrder). Every step of a chain goes
-- strictly backwards, so a cycle is impossible: no recursive check is needed.
-- On UPDATE, lessons that depend on this one are checked too (moving a lesson
-- can break its dependents).
CREATE PROCEDURE rule_LessonPrerequisite(
    IN p_lesson INT, IN p_title VARCHAR(100), IN p_course INT, IN p_unit INT,
    IN p_order INT, IN p_prereq INT, IN p_check_dependents BOOLEAN)
BEGIN
    DECLARE msg VARCHAR(128);
    DECLARE q_title VARCHAR(100);
    DECLARE q_course INT;
    DECLARE q_unit INT;
    DECLARE q_order INT;
    DECLARE d_title VARCHAR(100);
    DECLARE d_course INT;

    IF p_prereq IS NOT NULL THEN
        IF p_lesson <> 0 AND p_prereq = p_lesson THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'A lesson cannot be its own prerequisite (SC7).', MYSQL_ERRNO = 51073;
        END IF;
        SELECT Title, CourseID, UnitNumber, LessonOrder INTO q_title, q_course, q_unit, q_order
        FROM LESSON WHERE LessonID = p_prereq;
        IF q_course <> p_course THEN
            SET msg = LEFT(CONCAT('Prerequisite "', q_title, '" belongs to a different course than lesson "',
                p_title, '" (SC7).'), 128);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51071;
        ELSEIF q_unit > p_unit OR (q_unit = p_unit AND q_order >= p_order) THEN
            SET msg = LEFT(CONCAT('Prerequisite "', q_title, '" (unit ', q_unit, ', lesson ', q_order,
                ') must come before "', p_title, '" (unit ', p_unit, ', lesson ', p_order, ') (SC7).'), 128);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51072;
        END IF;
    END IF;

    IF p_check_dependents THEN
        SELECT Title, CourseID INTO d_title, d_course FROM LESSON
        WHERE PrerequisiteLessonID = p_lesson
          AND (CourseID <> p_course OR UnitNumber < p_unit
               OR (UnitNumber = p_unit AND LessonOrder <= p_order))
        LIMIT 1;
        IF d_title IS NOT NULL THEN
            SET msg = LEFT(CONCAT('"', p_title, '" must stay in the same course and before "', d_title,
                '", which has it as prerequisite (SC7).'), 128);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51072;
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_LESSON_BeforeInsert BEFORE INSERT ON LESSON
FOR EACH ROW CALL rule_LessonPrerequisite(NEW.LessonID, NEW.Title, NEW.CourseID, NEW.UnitNumber,
    NEW.LessonOrder, NEW.PrerequisiteLessonID, FALSE)$$

CREATE TRIGGER trg_LESSON_BeforeUpdate BEFORE UPDATE ON LESSON
FOR EACH ROW CALL rule_LessonPrerequisite(NEW.LessonID, NEW.Title, NEW.CourseID, NEW.UnitNumber,
    NEW.LessonOrder, NEW.PrerequisiteLessonID, TRUE)$$

-- ---------- SC10: ranks ----------
-- A rank can't be larger than the number of learners in that league.
CREATE PROCEDURE rule_LeagueRank(IN p_user INT, IN p_league INT, IN p_rank INT)
BEGIN
    DECLARE msg VARCHAR(128);
    DECLARE n INT;
    IF p_league IS NOT NULL AND p_rank IS NOT NULL THEN
        SELECT COUNT(*) + 1 INTO n FROM LEARNER WHERE LeagueID = p_league AND UserID <> p_user;
        IF p_rank > n THEN
            SET msg = LEFT(CONCAT('Rank ', p_rank, ' is impossible: league ', p_league, ' has only ', n,
                ' learner(s) (SC10).'), 128);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51101;
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_LEARNER_BeforeInsert BEFORE INSERT ON LEARNER
FOR EACH ROW CALL rule_LeagueRank(NEW.UserID, NEW.LeagueID, NEW.CurrentRank)$$

CREATE TRIGGER trg_LEARNER_BeforeUpdate BEFORE UPDATE ON LEARNER
FOR EACH ROW CALL rule_LeagueRank(NEW.UserID, NEW.LeagueID, NEW.CurrentRank)$$

-- Rank = position by WeeklyXP inside the league (ties: lower UserID first).
-- A trigger on LEARNER can't update LEARNER in MySQL (error 1442), so call this
-- after changing league data. NULL = every league.
-- Two steps, because MySQL checks UQ_LEARNER_LeagueRank row by row.
CREATE PROCEDURE sp_RefreshLeagueRanks(IN p_league INT)
BEGIN
    UPDATE LEARNER SET CurrentRank = NULL
    WHERE LeagueID = p_league OR (p_league IS NULL AND LeagueID IS NOT NULL);

    UPDATE LEARNER l
    JOIN (SELECT UserID,
                 ROW_NUMBER() OVER (PARTITION BY LeagueID ORDER BY WeeklyXP DESC, UserID) AS NewRank
          FROM LEARNER
          WHERE LeagueID = p_league OR (p_league IS NULL AND LeagueID IS NOT NULL)) r
      ON r.UserID = l.UserID
    SET l.CurrentRank = r.NewRank;
END$$

-- ---------- SC11: GemsSpent = Quantity x GemCost, the learner can afford it, gems are deducted ----------
-- (If anything fails, the whole INSERT is undone, including the deduction.)
CREATE TRIGGER trg_ITEM_PURCHASE_BeforeInsert BEFORE INSERT ON ITEM_PURCHASE
FOR EACH ROW
BEGIN
    DECLARE msg VARCHAR(128);
    DECLARE v_cost INT;
    DECLARE v_item VARCHAR(100);
    DECLARE v_balance INT;
    DECLARE v_user VARCHAR(30);

    SELECT GemCost, ItemName INTO v_cost, v_item FROM SHOP_ITEM WHERE ItemID = NEW.ItemID;
    IF NEW.GemsSpent <> NEW.Quantity * v_cost THEN
        SET msg = LEFT(CONCAT('GemsSpent for "', v_item, '" must be ', NEW.Quantity, ' x ', v_cost,
            ' = ', NEW.Quantity * v_cost, ' gems, not ', NEW.GemsSpent, ' (SC11).'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51111;
    END IF;

    SELECT l.GemsBalance, u.Username INTO v_balance, v_user
    FROM LEARNER l JOIN USERS u ON u.UserID = l.UserID
    WHERE l.UserID = NEW.LearnerID;
    IF v_balance < NEW.GemsSpent THEN
        SET msg = LEFT(CONCAT('"', v_user, '" has ', v_balance, ' gems but this purchase costs ',
            NEW.GemsSpent, ' gems (SC11).'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51112;
    END IF;

    UPDATE LEARNER SET GemsBalance = GemsBalance - NEW.GemsSpent WHERE UserID = NEW.LearnerID;
END$$

-- SC11: the price paid is fixed when the purchase is recorded, so purchases can't be edited
CREATE TRIGGER trg_ITEM_PURCHASE_BeforeUpdate BEFORE UPDATE ON ITEM_PURCHASE
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Purchase records cannot be edited: the gems were already deducted (SC11).',
            MYSQL_ERRNO = 51113;
END$$

-- ---------- SC12: a subscription can only be saved as Active while today is inside its period ----------
CREATE PROCEDURE rule_SubscriptionActive(IN p_status VARCHAR(10), IN p_start DATE, IN p_end DATE)
BEGIN
    IF p_status = 'Active' AND NOT (CURDATE() BETWEEN p_start AND p_end) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A subscription can only be Active while today is between StartDate and EndDate (SC12).',
                MYSQL_ERRNO = 51121;
    END IF;
END$$

CREATE TRIGGER trg_SUBSCRIPTION_BeforeInsert BEFORE INSERT ON SUBSCRIPTION
FOR EACH ROW CALL rule_SubscriptionActive(NEW.Status, NEW.StartDate, NEW.EndDate)$$

CREATE TRIGGER trg_SUBSCRIPTION_BeforeUpdate BEFORE UPDATE ON SUBSCRIPTION
FOR EACH ROW CALL rule_SubscriptionActive(NEW.Status, NEW.StartDate, NEW.EndDate)$$

-- ---------- SC14: an existing assignment keeps at least one exercise type ----------
-- (Deleting the assignment itself cascades without firing these.)
CREATE TRIGGER trg_ASSIGNMENT_EXERCISE_TYPE_AfterDelete AFTER DELETE ON ASSIGNMENT_EXERCISE_TYPE
FOR EACH ROW
BEGIN
    DECLARE msg VARCHAR(128);
    DECLARE v_title VARCHAR(150);
    SELECT AssignmentTitle INTO v_title FROM ASSIGNMENT
    WHERE ClassroomID = OLD.ClassroomID AND AssignmentNo = OLD.AssignmentNo;
    IF v_title IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ASSIGNMENT_EXERCISE_TYPE
        WHERE ClassroomID = OLD.ClassroomID AND AssignmentNo = OLD.AssignmentNo) THEN
        SET msg = LEFT(CONCAT('Assignment ', OLD.AssignmentNo, ' "', v_title,
            '" must keep at least one exercise type (SC14).'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51141;
    END IF;
END$$

CREATE TRIGGER trg_ASSIGNMENT_EXERCISE_TYPE_AfterUpdate AFTER UPDATE ON ASSIGNMENT_EXERCISE_TYPE
FOR EACH ROW
BEGIN
    DECLARE msg VARCHAR(128);
    DECLARE v_title VARCHAR(150);
    IF OLD.ClassroomID <> NEW.ClassroomID OR OLD.AssignmentNo <> NEW.AssignmentNo THEN
        SELECT AssignmentTitle INTO v_title FROM ASSIGNMENT
        WHERE ClassroomID = OLD.ClassroomID AND AssignmentNo = OLD.AssignmentNo;
        IF v_title IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM ASSIGNMENT_EXERCISE_TYPE
            WHERE ClassroomID = OLD.ClassroomID AND AssignmentNo = OLD.AssignmentNo) THEN
            SET msg = LEFT(CONCAT('Assignment ', OLD.AssignmentNo, ' "', v_title,
                '" must keep at least one exercise type (SC14).'), 128);
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg, MYSQL_ERRNO = 51141;
        END IF;
    END IF;
END$$

DELIMITER ;


/* =========================================================================
   SC12 housekeeping. Nothing fires when a date passes, so run this before
   showing subscriptions (or schedule it daily):

   UPDATE SUBSCRIPTION SET Status = 'Expired'
   WHERE Status = 'Active' AND EndDate < CURDATE();
   ========================================================================= */

-- Expect 18 tables, 22 triggers, 6 procedures
SELECT (SELECT COUNT(*) FROM information_schema.TABLES   WHERE TABLE_SCHEMA = 'DuolingoDB')   AS TableCount,
       (SELECT COUNT(*) FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = 'DuolingoDB') AS TriggerCount,
       (SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = 'DuolingoDB') AS ProcedureCount;
