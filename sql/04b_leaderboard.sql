-- Part 2.3b: course leaderboard (query only, no data changes).
-- For one course, every enrolled learner gets: lessons completed, total XP,
-- average accuracy, counting only completions inside the date range.
-- Learners with less than p_MinXP are removed by HAVING.
-- NULL p_FromDate / p_ToDate = no limit on that side. NULL p_MinXP = 0.
-- Inputs are validated by the app (screen 3.3): this procedure only has SELECT.
USE DuolingoDB;
DROP PROCEDURE IF EXISTS sp_CourseLeaderboard;

DELIMITER $$
CREATE PROCEDURE sp_CourseLeaderboard(
    IN p_CourseID INT,
    IN p_FromDate DATE,
    IN p_ToDate   DATE,
    IN p_MinXP    INT)
BEGIN
    SELECT
        RANK() OVER (ORDER BY IFNULL(SUM(lc.EarnedXP), 0) DESC) AS RankNo,
        u.UserID,
        u.Username,
        CONCAT(u.LastName, ' ', u.FirstName)                    AS FullName,
        COUNT(lc.LessonID)                                      AS LessonsCompleted,
        IFNULL(SUM(lc.EarnedXP), 0)                             AS TotalXP,
        ROUND(AVG(lc.Accuracy), 2)                              AS AvgAccuracy
    FROM COURSE_ENROLLMENT ce
    JOIN USERS u  ON u.UserID = ce.LearnerID
    LEFT JOIN LESSON ls ON ls.CourseID = ce.CourseID
    -- the date range is in the ON clause, so learners with no completion in
    -- the range still appear (with 0 XP) and HAVING decides whether they stay
    LEFT JOIN LESSON_COMPLETION lc
           ON lc.LessonID  = ls.LessonID
          AND lc.LearnerID = ce.LearnerID
          AND (p_FromDate IS NULL OR lc.CompletedAt >= p_FromDate)
          AND (p_ToDate   IS NULL OR lc.CompletedAt <  DATE_ADD(p_ToDate, INTERVAL 1 DAY))
    WHERE ce.CourseID = p_CourseID
    GROUP BY u.UserID, u.Username, u.FirstName, u.LastName
    HAVING IFNULL(SUM(lc.EarnedXP), 0) >= IFNULL(p_MinXP, 0)
    ORDER BY TotalXP DESC, AvgAccuracy DESC, u.Username;
END$$
DELIMITER ;
