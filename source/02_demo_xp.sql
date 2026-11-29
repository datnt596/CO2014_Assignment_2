-- Simulation only: disposable DuolingoDB. See docs/SIMULATION.md.
USE DuolingoDB;
SELECT UserID, TotalXP FROM LEARNER WHERE UserID=@a; -- 122 nếu trigger XP hoạt động
SELECT CourseXP FROM COURSE_ENROLLMENT WHERE LearnerID=@a AND CourseID=@course;
SELECT SUM(EarnedXP) AS ExpectedXP FROM LESSON_COMPLETION WHERE LearnerID=@a;
SAVEPOINT xp_demo;
UPDATE LESSON_COMPLETION SET EarnedXP=25 WHERE LearnerID=@a AND LessonID=@l2;
SELECT TotalXP FROM LEARNER WHERE UserID=@a; -- 127
DELETE FROM LESSON_COMPLETION WHERE LearnerID=@a AND LessonID=@l4;
SELECT TotalXP FROM LEARNER WHERE UserID=@a; -- vẫn 127 (xóa completion 0 XP)
ROLLBACK TO SAVEPOINT xp_demo;
