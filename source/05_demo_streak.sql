-- Simulation only: disposable DuolingoDB. See docs/SIMULATION.md.
USE DuolingoDB;
SELECT fn_CurrentStreak(@a) AS ThreeDays, -- 3 dù có 2 completion hôm nay
       fn_CurrentStreak(@b) AS InstructorOnly, -- NULL
       fn_CurrentStreak(@c) AS DualRoleNoActivity; -- 0
SAVEPOINT streak_demo;
DELETE FROM LESSON_COMPLETION WHERE LearnerID=@a AND LessonID=@l2;
SELECT fn_CurrentStreak(@a) AS Gap; -- 1
DELETE FROM LESSON_COMPLETION WHERE LearnerID=@a AND LessonID IN (@l3,@l4);
SELECT fn_CurrentStreak(@a) AS NoToday; -- 0
ROLLBACK TO SAVEPOINT streak_demo;
ROLLBACK; -- kết thúc toàn bộ fixture, không giữ dữ liệu demo
