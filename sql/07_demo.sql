USE DuolingoDB;

-- =========================================================================
-- DEMO BLOCK
-- Run after 01 -> 06, with 06_seed loaded the same day (streaks, leagues and
-- "today" are counted from the seed's dates). Run one numbered case at a time,
-- or the whole file: the blocked cases raise errors on purpose (DBeaver: Ignore All).
-- Every case that changes data rolls back or cleans up after itself, so the
-- file can be run again without reloading the seed.
-- =========================================================================

-- Demo variables (same values as the end of 06_seed.sql), so this file also runs in its own session
SET @course_id            = 2;    -- Japanese for Vietnamese Speakers
SET @learner_ok           = 9;    -- tung.vo: enrolled in course 2, completed none of lessons 7, 8, 9
SET @learner_unreg        = 12;   -- nhi.bui: not enrolled in any course
SET @learner_cascade      = 2;    -- lan.nguyen: follows, enrolment, lessons, league, purchases, submissions
SET @lesson_1             = 8;    -- no prerequisite
SET @lesson_2             = 9;    -- prerequisite: lesson 8
SET @lesson_other_prereq  = 7;    -- earlier lesson of the same course that tung.vo has not completed

-- 0. Verify schema object counts after loading triggers (expected 18 / 36 / 14 / 2)
SELECT (SELECT COUNT(*) FROM information_schema.TABLES   WHERE TABLE_SCHEMA = 'DuolingoDB')   AS TableCount,
       (SELECT COUNT(*) FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = 'DuolingoDB') AS TriggerCount,
       (SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = 'DuolingoDB' AND ROUTINE_TYPE = 'PROCEDURE') AS ProcedureCount,
       (SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = 'DuolingoDB' AND ROUTINE_TYPE = 'FUNCTION')  AS FunctionCount;

-- -------------------------------------------------------------------------
-- 01_schema (DEMO)
-- 1. Allowed full user deletion with cascading rows: triggers do not falsely block cascade cleanup
START TRANSACTION;
DELETE FROM USER_FOLLOWS
 WHERE FollowerID = @learner_cascade OR FolloweeID = @learner_cascade;
DELETE FROM USERS
 WHERE UserID = @learner_cascade;
SELECT COUNT(*) AS RemainingUserRows
  FROM USERS
 WHERE UserID = @learner_cascade;
ROLLBACK;
-- -------------------------------------------------------------------------

-- -------------------------------------------------------------------------
-- 02a_trigger_sc8
-- 2. Valid INSERT on LESSON_COMPLETION: enrolled learner completes lesson 1, then lesson 2 (prerequisite)
START TRANSACTION;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_ok, @lesson_1, NOW(), 10, 95.00);
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_ok, @lesson_2, NOW(), 15, 92.50);
SELECT * FROM LESSON_COMPLETION
 WHERE LearnerID = @learner_ok AND LessonID IN (@lesson_1, @lesson_2);
ROLLBACK;

-- 3. Blocked INSERT (50202): learner is not enrolled in the lesson's course
START TRANSACTION;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_unreg, @lesson_1, NOW(), 10, 100.00);
ROLLBACK;


-- 4. Blocked INSERT (50204): prerequisite lesson has not been completed yet
START TRANSACTION;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_ok, @lesson_2, NOW(), 15, 88.00);
ROLLBACK;


-- 5. Blocked INSERT (50201): CompletedAt is in the future
START TRANSACTION;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_ok, @lesson_1, DATE_ADD(NOW(), INTERVAL 2 DAY), 10, 90.00);
ROLLBACK;


-- 6. Blocked INSERT (50203): CompletedAt is earlier than EnrolledDate
START TRANSACTION;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
SELECT @learner_ok, @lesson_1,TIMESTAMP(DATE_SUB(EnrolledDate, INTERVAL 1 DAY), '12:00:00'), 10, 90.00
  FROM COURSE_ENROLLMENT
 WHERE LearnerID = @learner_ok AND CourseID = @course_id;
ROLLBACK;


-- 7. Blocked UPDATE (50201 / 50203): updating CompletedAt into the future
START TRANSACTION;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_ok, @lesson_1, NOW(), 10, 95.00);
UPDATE LESSON_COMPLETION
   SET CompletedAt = DATE_ADD(NOW(), INTERVAL 1 DAY)
 WHERE LearnerID = @learner_ok AND LessonID = @lesson_1;
ROLLBACK;


-- 8. Blocked DELETE on COURSE_ENROLLMENT (50205): learner already completed lessons in the course
START TRANSACTION;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_ok, @lesson_1, NOW(), 10, 95.00);
DELETE FROM COURSE_ENROLLMENT
 WHERE LearnerID = @learner_ok AND CourseID = @course_id;
ROLLBACK;


-- 9. Blocked UPDATE on LESSON.PrerequisiteLessonID (50206):
-- learner completed @lesson_2 without completing @lesson_other_prereq
START TRANSACTION;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_ok, @lesson_1, NOW(), 10, 95.00),
       (@learner_ok, @lesson_2, NOW(), 15, 90.00);
UPDATE LESSON
   SET PrerequisiteLessonID = @lesson_other_prereq
 WHERE LessonID = @lesson_2;
ROLLBACK;


-- 9a. Blocked DELETE on LESSON_COMPLETION (50207): lesson 2 is completed, so its prerequisite can't be removed
START TRANSACTION;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_ok, @lesson_1, NOW(), 10, 95.00),
       (@learner_ok, @lesson_2, NOW(), 15, 90.00);
DELETE FROM LESSON_COMPLETION
 WHERE LearnerID = @learner_ok AND LessonID = @lesson_1;
ROLLBACK;


-- 9b. Blocked UPDATE on LESSON_COMPLETION (50207): the lesson-1 completion is moved to lesson 2,
--     which needs lesson 1 (BEFORE UPDATE still sees the old row, so this needs its own check)
START TRANSACTION;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_ok, @lesson_1, NOW(), 10, 95.00);
UPDATE LESSON_COMPLETION
   SET LessonID = @lesson_2
 WHERE LearnerID = @learner_ok AND LessonID = @lesson_1;
ROLLBACK;


-- 9c. Blocked UPDATE on COURSE_ENROLLMENT (50208): EnrolledDate moved after the first completed lesson
--     (minh.nguyen enrolled in English weeks before his first lesson there)
START TRANSACTION;
UPDATE COURSE_ENROLLMENT
   SET EnrolledDate = CURDATE()
 WHERE LearnerID = 1 AND CourseID = 1;
ROLLBACK;


-- 9d. Blocked UPDATE on COURSE_ENROLLMENT (50205): an enrolment with completed lessons moved to another course
START TRANSACTION;
UPDATE COURSE_ENROLLMENT
   SET CourseID = 3
 WHERE LearnerID = 1 AND CourseID = 1;
ROLLBACK;


-- 9e. Blocked UPDATE on LESSON (50209): lesson 7, completed by 3 learners, moved to the English course
START TRANSACTION;
UPDATE LESSON
   SET CourseID = 1, UnitNumber = 2, LessonOrder = 4
 WHERE LessonID = 7;
ROLLBACK;
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 02b_trigger_xp  (2.2.2: EarnedXP -> CourseXP -> TotalXP, then WeeklyXP and the league rank)
-- tung.vo (9) and bao.tran (4) are the two learners of the Gold league (LeagueID 3).
-- 10. Starting point: tung.vo has 35 XP (all from Spanish), 0 XP this week, rank 2 in Gold
START TRANSACTION;
SELECT u.Username, ce.CourseID, ce.CourseXP, l.TotalXP, l.WeeklyXP, l.CurrentRank
  FROM LEARNER l
  JOIN USERS u ON u.UserID = l.UserID
  LEFT JOIN COURSE_ENROLLMENT ce ON ce.LearnerID = l.UserID
 WHERE l.LeagueID = 3
 ORDER BY l.CurrentRank, ce.CourseID;

-- 11. INSERT: tung.vo completes Japanese lesson 8 for 10 XP
--     CourseXP (course 2) 0 -> 10, TotalXP 35 -> 45, WeeklyXP 0 -> 10, rank 2 -> 1
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (9, 8, NOW(), 10, 95.00);
SELECT u.Username, ce.CourseID, ce.CourseXP, l.TotalXP, l.WeeklyXP, l.CurrentRank
  FROM LEARNER l
  JOIN USERS u ON u.UserID = l.UserID
  LEFT JOIN COURSE_ENROLLMENT ce ON ce.LearnerID = l.UserID
 WHERE l.LeagueID = 3
 ORDER BY l.CurrentRank, ce.CourseID;

-- 12. UPDATE: the completion is re-scored to 40 XP -> CourseXP 40, TotalXP 75, WeeklyXP 40
UPDATE LESSON_COMPLETION SET EarnedXP = 40 WHERE LearnerID = 9 AND LessonID = 8;
SELECT u.Username, ce.CourseID, ce.CourseXP, l.TotalXP, l.WeeklyXP, l.CurrentRank
  FROM LEARNER l
  JOIN USERS u ON u.UserID = l.UserID
  LEFT JOIN COURSE_ENROLLMENT ce ON ce.LearnerID = l.UserID
 WHERE l.LeagueID = 3
 ORDER BY l.CurrentRank, ce.CourseID;

-- 13. DELETE: the completion is removed -> back to 0 / 35 / 0 and rank 2
DELETE FROM LESSON_COMPLETION WHERE LearnerID = 9 AND LessonID = 8;
SELECT u.Username, ce.CourseID, ce.CourseXP, l.TotalXP, l.WeeklyXP, l.CurrentRank
  FROM LEARNER l
  JOIN USERS u ON u.UserID = l.UserID
  LEFT JOIN COURSE_ENROLLMENT ce ON ce.LearnerID = l.UserID
 WHERE l.LeagueID = 3
 ORDER BY l.CurrentRank, ce.CourseID;
ROLLBACK;

-- 14. A new enrolment can't start with made-up XP: the 999 below is replaced by the real value, 0
START TRANSACTION;
INSERT INTO COURSE_ENROLLMENT (LearnerID, CourseID, EnrolledDate, CourseXP)
VALUES (12, 1, CURDATE(), 999);
SELECT LearnerID, CourseID, CourseXP FROM COURSE_ENROLLMENT WHERE LearnerID = 12;
ROLLBACK;

-- 14a. Derived values can't be typed in: CourseXP 999 and TotalXP 5 are replaced by the real values
--      (minh.nguyen: 102 XP in English, 142 XP in total)
START TRANSACTION;
UPDATE COURSE_ENROLLMENT SET CourseXP = 999 WHERE LearnerID = 1 AND CourseID = 1;
UPDATE LEARNER SET TotalXP = 5 WHERE UserID = 1;
SELECT ce.CourseXP, l.TotalXP
  FROM COURSE_ENROLLMENT ce
  JOIN LEARNER l ON l.UserID = ce.LearnerID
 WHERE ce.LearnerID = 1 AND ce.CourseID = 1;
ROLLBACK;
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 03_users_crud
-- 15. Valid INSERT: new user who is both learner and instructor (returns NewUserID)
CALL sp_InsertUser('demo.user', 'demo.user@gmail.com', 'demo1234', 'Demo', 'Nguyen Van',
                   NULL, TRUE, TRUE, 'HCMUT', 'Computer Science');
SET @demo_user = (SELECT UserID FROM USERS WHERE Username = 'demo.user');
SELECT u.UserID, u.Username, u.JoinDate, l.UserID IS NOT NULL AS IsLearner,
       i.SchoolName, i.Department
  FROM USERS u
  LEFT JOIN LEARNER l ON l.UserID = u.UserID
  LEFT JOIN INSTRUCTOR i ON i.UserID = u.UserID
 WHERE u.UserID = @demo_user;

-- 16. Blocked INSERTs, one per rule
CALL sp_InsertUser('demo.user', 'other@gmail.com', 'demo1234', 'A', 'B', NULL, TRUE, FALSE, NULL, NULL);           -- 50103 username taken
CALL sp_InsertUser('bad name', 'other@gmail.com', 'demo1234', 'A', 'B', NULL, TRUE, FALSE, NULL, NULL);            -- 50102 username format
CALL sp_InsertUser('demo.two', 'not-an-email', 'demo1234', 'A', 'B', NULL, TRUE, FALSE, NULL, NULL);               -- 50105 email format
CALL sp_InsertUser('demo.two', 'DEMO.USER@gmail.com', 'demo1234', 'A', 'B', NULL, TRUE, FALSE, NULL, NULL);        -- 50106 email taken
CALL sp_InsertUser('demo.two', 'demo.two@gmail.com', '123', 'A', 'B', NULL, TRUE, FALSE, NULL, NULL);              -- 50107 password too short
CALL sp_InsertUser('demo.two', 'demo.two@gmail.com', 'demo1234', '  ', 'B', NULL, TRUE, FALSE, NULL, NULL);        -- 50108 blank name
CALL sp_InsertUser('demo.two', 'demo.two@gmail.com', 'demo1234', 'A', 'B', CURDATE() + INTERVAL 1 DAY, TRUE, FALSE, NULL, NULL); -- 50109 future join date
CALL sp_InsertUser('demo.two', 'demo.two@gmail.com', 'demo1234', 'A', 'B', NULL, FALSE, FALSE, NULL, NULL);        -- 50110 no role
CALL sp_InsertUser('demo.two', 'demo.two@gmail.com', 'demo1234', 'A', 'B', NULL, FALSE, TRUE, NULL, NULL);         -- 50111 instructor without school

-- 17. Valid UPDATE: new username and email; NULL password keeps the old hash
CALL sp_UpdateUser(@demo_user, 'demo.user2', 'demo.user2@gmail.com', NULL, 'Demo', 'Nguyen Thi', NULL);
SELECT UserID, Username, Email, FirstName, LastName FROM USERS WHERE UserID = @demo_user;

-- 18. Blocked UPDATEs
CALL sp_UpdateUser(@demo_user, 'demo.user2', 'minh.nguyen@gmail.com', NULL, 'Demo', 'Nguyen', NULL); -- 50106 email of another user
CALL sp_UpdateUser(99999, 'ghost', 'ghost@gmail.com', NULL, 'A', 'B', NULL);                          -- 50112 user does not exist
CALL sp_UpdateUser(1, 'minh.nguyen', 'minh.nguyen@gmail.com', NULL, 'Minh', 'Nguyễn Văn', CURDATE()); -- 51032 (schema trigger) follows dated before the new join date

-- 19. Blocked DELETEs
CALL sp_DeleteUser((SELECT MIN(InstructorID) FROM CLASSROOM));                         -- 50114 still manages a classroom
CALL sp_DeleteUser((SELECT MIN(LearnerID) FROM SUBSCRIPTION WHERE Status = 'Active')); -- 50115 active subscription
CALL sp_DeleteUser(99999);                                                              -- 50113 user does not exist

-- 20. Valid DELETE: removes the demo user, their roles and follow rows
CALL sp_DeleteUser(@demo_user);
SELECT COUNT(*) AS RemainingDemoUser FROM USERS WHERE UserID = @demo_user;
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 04a_search_users  (2.3a: USERS + LEARNER + INSTRUCTOR, WHERE + ORDER BY)
-- Parameters: keyword, role (all / learner / instructor / both), joined from, joined to,
--             sort by (username / name / email / join_date / xp), direction (asc / desc).
--             NULL means "no filter" or the default.
-- 21. Everyone with the default filters: 18 users sorted by username
CALL sp_SearchUsers(NULL, NULL, NULL, NULL, NULL, NULL);

-- 22. Learners whose username, email or name contains "nguyen", most XP first (minh.nguyen 142 XP on top)
CALL sp_SearchUsers('nguyen', 'learner', NULL, NULL, 'xp', 'desc');

-- 23. Users who are both learner and instructor: dung.hoang and phuong.ly
CALL sp_SearchUsers(NULL, 'both', NULL, NULL, 'name', 'asc');

-- 24. Instructors who joined in the last 365 days, oldest first (thu.nguyen joined earlier, so she is left out)
CALL sp_SearchUsers(NULL, 'instructor', CURDATE() - INTERVAL 365 DAY, CURDATE(), 'join_date', 'asc');

-- 25. Vietnamese keyword: matches the family name "Nguyễn"; a full name in Vietnamese order works too
CALL sp_SearchUsers('Nguyễn', 'all', NULL, NULL, 'name', 'asc');
CALL sp_SearchUsers('Nguyễn Văn Minh', NULL, NULL, NULL, NULL, NULL);

-- 26. Blocked inputs
CALL sp_SearchUsers(NULL, 'admin', NULL, NULL, NULL, NULL);                         -- 50301 invalid role
CALL sp_SearchUsers(NULL, NULL, NULL, NULL, 'age', NULL);                           -- 50302 invalid sort field
CALL sp_SearchUsers(NULL, NULL, NULL, NULL, NULL, 'up');                            -- 50303 invalid sort direction
CALL sp_SearchUsers(NULL, NULL, CURDATE(), CURDATE() - INTERVAL 1 DAY, NULL, NULL); -- 50304 from date after to date
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 04b_leaderboard  (2.3b: JOIN + WHERE + GROUP BY + HAVING + ORDER BY)
-- Parameters: course, from date, to date (NULL = no limit), minimum XP (HAVING, NULL = 0)
-- 27. English course (1), all time: 7 learners, minh.nguyen first with 102 XP, huy.pham last with 0
CALL sp_CourseLeaderboard(1, NULL, NULL, NULL);

-- 28. Only completions in the last 14 days (WHERE): totals change, e.g. an.le 70 -> 0, mai.tran 20 -> 10
CALL sp_CourseLeaderboard(1, CURDATE() - INTERVAL 14 DAY, CURDATE(), NULL);

-- 29. Only learners with at least 30 XP in the course (HAVING): 4 learners left
CALL sp_CourseLeaderboard(1, NULL, NULL, 30);

-- 30. Nobody has 1000 XP in the course: empty result
CALL sp_CourseLeaderboard(1, NULL, NULL, 1000);
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 05a_fn_streak  (2.4a: a cursor walks the learner's study days, newest first)
-- Streak = number of consecutive days with a completed lesson, ending today.
-- 31. Computed streak next to the stored CurrentStreak: they match for every learner
SELECT u.UserID, u.Username, l.CurrentStreak AS StoredStreak, fn_CurrentStreak(u.UserID) AS ComputedStreak
  FROM LEARNER l
  JOIN USERS u ON u.UserID = l.UserID
 ORDER BY ComputedStreak DESC, u.UserID;

-- 32. A user who is only an instructor has no streak: NULL
SELECT fn_CurrentStreak(14) AS InstructorStreak;

-- 33. lan.nguyen studied today and 2 days ago, not yesterday (streak 1).
--     A lesson completed yesterday fills the gap -> streak 3
START TRANSACTION;
SELECT fn_CurrentStreak(2) AS StreakBefore;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (2, 4, CURDATE() - INTERVAL 1 DAY + INTERVAL 19 HOUR, 15, 90.00);
SELECT fn_CurrentStreak(2) AS StreakAfter;
ROLLBACK;

-- 34. Blocked inputs
SELECT fn_CurrentStreak(NULL);   -- 50401 user id is required
SELECT fn_CurrentStreak(99999);  -- 50402 user does not exist
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 05b_fn_progress  (2.4b: a cursor walks the course's lessons in order)
-- Progress = completed lessons / lessons in the course, as a percentage.
-- 35. English course (6 lessons), every enrolled learner: from 100.00 (minh.nguyen) down to 0.00 (huy.pham)
SELECT u.UserID, u.Username, fn_CourseProgress(ce.LearnerID, ce.CourseID) AS ProgressPct
  FROM COURSE_ENROLLMENT ce
  JOIN USERS u ON u.UserID = ce.LearnerID
 WHERE ce.CourseID = 1
 ORDER BY ProgressPct DESC, u.UserID;

-- 36. lan.nguyen finishes one more English lesson: 50.00 -> 66.67
START TRANSACTION;
SELECT fn_CourseProgress(2, 1) AS ProgressBefore;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (2, 4, NOW(), 15, 90.00);
SELECT fn_CourseProgress(2, 1) AS ProgressAfter;
ROLLBACK;

-- 37. Blocked inputs
SELECT fn_CourseProgress(NULL, 1);   -- 50421 learner id is NULL
SELECT fn_CourseProgress(1, NULL);   -- 50422 course id is NULL
SELECT fn_CourseProgress(14, 1);     -- 50423 user 14 is not a learner
SELECT fn_CourseProgress(1, 999);    -- 50424 course does not exist
SELECT fn_CourseProgress(12, 1);     -- 50425 nhi.bui is not enrolled in the course

-- 38. Blocked: a course with no lessons yet has no progress (50426)
START TRANSACTION;
INSERT INTO COURSE (Title, SourceLanguage, TargetLanguage, Category)
VALUES ('Korean for Vietnamese Speakers', 'Vietnamese', 'Korean', 'Language');
SET @empty_course = LAST_INSERT_ID();
INSERT INTO COURSE_ENROLLMENT (LearnerID, CourseID, EnrolledDate) VALUES (12, @empty_course, CURDATE());
SELECT fn_CourseProgress(12, @empty_course);   -- 50426
ROLLBACK;
-- -------------------------------------------------------------------------
