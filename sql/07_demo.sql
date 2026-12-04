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
-- -------------------------------------------------------------------------


-- -------------------------------------------------------------------------
-- 02b_trigger_xp
-- -------------------------------------------------------------------------

-- -------------------------------------------------------------------------
-- 03_users_crud
-- 10. Valid INSERT: new user who is both learner and instructor (returns NewUserID)
CALL sp_InsertUser('demo.user', 'demo.user@gmail.com', 'demo1234', 'Demo', 'Nguyen Van',
                   NULL, TRUE, TRUE, 'HCMUT', 'Computer Science');
SET @demo_user = (SELECT UserID FROM USERS WHERE Username = 'demo.user');
SELECT u.UserID, u.Username, u.JoinDate, l.UserID IS NOT NULL AS IsLearner,
       i.SchoolName, i.Department
  FROM USERS u
  LEFT JOIN LEARNER l ON l.UserID = u.UserID
  LEFT JOIN INSTRUCTOR i ON i.UserID = u.UserID
 WHERE u.UserID = @demo_user;

-- 11. Blocked INSERTs, one per rule
CALL sp_InsertUser('demo.user', 'other@gmail.com', 'demo1234', 'A', 'B', NULL, TRUE, FALSE, NULL, NULL);           -- 50103 username taken
CALL sp_InsertUser('bad name', 'other@gmail.com', 'demo1234', 'A', 'B', NULL, TRUE, FALSE, NULL, NULL);            -- 50102 username format
CALL sp_InsertUser('demo.two', 'not-an-email', 'demo1234', 'A', 'B', NULL, TRUE, FALSE, NULL, NULL);               -- 50105 email format
CALL sp_InsertUser('demo.two', 'DEMO.USER@gmail.com', 'demo1234', 'A', 'B', NULL, TRUE, FALSE, NULL, NULL);        -- 50106 email taken
CALL sp_InsertUser('demo.two', 'demo.two@gmail.com', '123', 'A', 'B', NULL, TRUE, FALSE, NULL, NULL);              -- 50107 password too short
CALL sp_InsertUser('demo.two', 'demo.two@gmail.com', 'demo1234', '  ', 'B', NULL, TRUE, FALSE, NULL, NULL);        -- 50108 blank name
CALL sp_InsertUser('demo.two', 'demo.two@gmail.com', 'demo1234', 'A', 'B', CURDATE() + INTERVAL 1 DAY, TRUE, FALSE, NULL, NULL); -- 50109 future join date
CALL sp_InsertUser('demo.two', 'demo.two@gmail.com', 'demo1234', 'A', 'B', NULL, FALSE, FALSE, NULL, NULL);        -- 50110 no role
CALL sp_InsertUser('demo.two', 'demo.two@gmail.com', 'demo1234', 'A', 'B', NULL, FALSE, TRUE, NULL, NULL);         -- 50111 instructor without school

-- 12. Valid UPDATE: new username and email; NULL password keeps the old hash
CALL sp_UpdateUser(@demo_user, 'demo.user2', 'demo.user2@gmail.com', NULL, 'Demo', 'Nguyen Thi', NULL);
SELECT UserID, Username, Email, FirstName, LastName FROM USERS WHERE UserID = @demo_user;

-- 13. Blocked UPDATEs
CALL sp_UpdateUser(@demo_user, 'demo.user2', 'minh.nguyen@gmail.com', NULL, 'Demo', 'Nguyen', NULL); -- 50106 email of another user
CALL sp_UpdateUser(99999, 'ghost', 'ghost@gmail.com', NULL, 'A', 'B', NULL);                          -- 50112 user does not exist
CALL sp_UpdateUser(1, 'minh.nguyen', 'minh.nguyen@gmail.com', NULL, 'Minh', 'Nguyễn Văn', CURDATE()); -- 51032 (schema trigger) follows dated before the new join date

-- 14. Blocked DELETEs
CALL sp_DeleteUser((SELECT MIN(InstructorID) FROM CLASSROOM));                         -- 50114 still manages a classroom
CALL sp_DeleteUser((SELECT MIN(LearnerID) FROM SUBSCRIPTION WHERE Status = 'Active')); -- 50115 active subscription
CALL sp_DeleteUser(99999);                                                              -- 50113 user does not exist

-- 15. Valid DELETE: removes the demo user, their roles and follow rows
CALL sp_DeleteUser(@demo_user);
SELECT COUNT(*) AS RemainingDemoUser FROM USERS WHERE UserID = @demo_user;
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

