USE DuolingoDB;

-- =========================================================================
-- DEMO BLOCK
-- =========================================================================

-- 0. Verify schema object counts after loading triggers
SELECT (SELECT COUNT(*) FROM information_schema.TABLES   WHERE TABLE_SCHEMA = 'DuolingoDB')   AS TableCount,
       (SELECT COUNT(*) FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = 'DuolingoDB') AS TriggerCount,
       (SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = 'DuolingoDB') AS ProcedureCount;

-- -------------------------------------------------------------------------
-- 01_schema (DEMO)
-- 1. Valid INSERT on LESSON_COMPLETION: enrolled learner completes lesson 1, then lesson 2 (prerequisite)
START TRANSACTION;
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_ok, @lesson_1, NOW(), 10, 95.00);
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy)
VALUES (@learner_ok, @lesson_2, NOW(), 15, 92.50);
SELECT * FROM LESSON_COMPLETION
 WHERE LearnerID = @learner_ok AND LessonID IN (@lesson_1, @lesson_2);
ROLLBACK;

-- 2. Allowed full user deletion with cascading rows: triggers do not falsely block cascade cleanup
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
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 02b_trigger_xp
-- -------------------------------------------------------------------------

-- -------------------------------------------------------------------------
-- 03_users_crud
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 04a_search_users
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 04b_leaderboard
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 05a_fn_streak
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 05b_fn_progress
-- -------------------------------------------------------------------------

