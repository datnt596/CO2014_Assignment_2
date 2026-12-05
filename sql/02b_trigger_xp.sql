-- 2.2.2  Derived XP (SC9): EarnedXP -> CourseXP -> TotalXP, then WeeklyXP and the league rank.
-- Every statement that can change CourseXP or TotalXP, and what keeps them right:
--   INSERT / UPDATE / DELETE LESSON_COMPLETION  rule_RecalcXP: CourseXP first, then TotalXP
--   INSERT / UPDATE COURSE_ENROLLMENT           CourseXP is recomputed, a typed-in value is ignored
--   DELETE COURSE_ENROLLMENT                    only without completions (02a, 50205), so CourseXP = 0
--   INSERT / UPDATE LEARNER                     TotalXP is recomputed, a typed-in value is ignored
--   UPDATE LESSON to another course             refused when completed (02a, 50209)
--   DELETE LESSON                               refused when completed (FK_LESSON_COMPLETION_LESSON)
USE DuolingoDB;

DROP TRIGGER IF EXISTS trg_LESSON_COMPLETION_AfterInsert;
DROP TRIGGER IF EXISTS trg_LESSON_COMPLETION_AfterUpdate;
DROP TRIGGER IF EXISTS trg_LESSON_COMPLETION_AfterDelete;
DROP TRIGGER IF EXISTS trg_COURSE_ENROLLMENT_BeforeInsert;
DROP TRIGGER IF EXISTS trg_COURSE_ENROLLMENT_BeforeUpdate_XP;
DROP TRIGGER IF EXISTS trg_LEARNER_BeforeInsert_XP;
DROP TRIGGER IF EXISTS trg_LEARNER_BeforeUpdate_XP;
DROP PROCEDURE IF EXISTS rule_RecalcXP;

DELIMITER $$

-- Recalculates everything that depends on one (learner, lesson) completion, in dependency order.
CREATE PROCEDURE rule_RecalcXP(IN p_learner INT, IN p_lesson INT)
BEGIN
    DECLARE v_course INT;
    DECLARE v_league INT;

    SELECT CourseID INTO v_course FROM LESSON WHERE LessonID = p_lesson;

    -- Step 1: CourseXP = sum of EarnedXP of this learner's completed lessons in the course
    UPDATE COURSE_ENROLLMENT
    SET CourseXP = (SELECT COALESCE(SUM(lc.EarnedXP), 0)
                    FROM LESSON_COMPLETION lc
                    JOIN LESSON l ON l.LessonID = lc.LessonID
                    WHERE lc.LearnerID = p_learner AND l.CourseID = v_course)
    WHERE LearnerID = p_learner AND CourseID = v_course;

    -- Step 2: TotalXP = sum of the learner's CourseXP (needs step 1 to be finished)
    UPDATE LEARNER
    SET TotalXP = (SELECT COALESCE(SUM(CourseXP), 0)
                   FROM COURSE_ENROLLMENT
                   WHERE LearnerID = p_learner)
    WHERE UserID = p_learner;

    -- Step 3: WeeklyXP = XP earned inside the week of the learner's league, then re-rank the league
    SELECT LeagueID INTO v_league FROM LEARNER WHERE UserID = p_learner;
    IF v_league IS NOT NULL THEN
        UPDATE LEARNER l
        JOIN LEAGUE g ON g.LeagueID = l.LeagueID
        SET l.WeeklyXP = (SELECT COALESCE(SUM(lc.EarnedXP), 0)
                          FROM LESSON_COMPLETION lc
                          WHERE lc.LearnerID = l.UserID
                            AND lc.CompletedAt >= g.WeekStartDate
                            AND lc.CompletedAt <  DATE_ADD(g.WeekEndDate, INTERVAL 1 DAY))
        WHERE l.UserID = p_learner;

        CALL sp_RefreshLeagueRanks(v_league);
    END IF;
END$$

CREATE TRIGGER trg_LESSON_COMPLETION_AfterInsert
AFTER INSERT ON LESSON_COMPLETION
FOR EACH ROW
BEGIN
    CALL rule_RecalcXP(NEW.LearnerID, NEW.LessonID);
END$$

CREATE TRIGGER trg_LESSON_COMPLETION_AfterUpdate
AFTER UPDATE ON LESSON_COMPLETION
FOR EACH ROW
BEGIN
    CALL rule_RecalcXP(NEW.LearnerID, NEW.LessonID);
    -- The row moved to another learner or lesson: the old learner / course lost XP
    IF OLD.LearnerID <> NEW.LearnerID OR OLD.LessonID <> NEW.LessonID THEN
        CALL rule_RecalcXP(OLD.LearnerID, OLD.LessonID);
    END IF;
END$$

CREATE TRIGGER trg_LESSON_COMPLETION_AfterDelete
AFTER DELETE ON LESSON_COMPLETION
FOR EACH ROW
BEGIN
    CALL rule_RecalcXP(OLD.LearnerID, OLD.LessonID);
END$$

-- A new enrolment starts with the XP the learner already has in that course
-- (0 in practice, because SC8 forbids completing lessons without enrolling),
-- whatever value the INSERT statement supplied.
CREATE TRIGGER trg_COURSE_ENROLLMENT_BeforeInsert
BEFORE INSERT ON COURSE_ENROLLMENT
FOR EACH ROW
BEGIN
    SET NEW.CourseXP = (SELECT COALESCE(SUM(lc.EarnedXP), 0)
                        FROM LESSON_COMPLETION lc
                        JOIN LESSON l ON l.LessonID = lc.LessonID
                        WHERE lc.LearnerID = NEW.LearnerID AND l.CourseID = NEW.CourseID);
END$$

-- The same on UPDATE: CourseXP = 999 typed by hand is replaced by the real value.
-- Step 1 of rule_RecalcXP goes through here too and gets the same value.
CREATE TRIGGER trg_COURSE_ENROLLMENT_BeforeUpdate_XP
BEFORE UPDATE ON COURSE_ENROLLMENT
FOR EACH ROW
BEGIN
    SET NEW.CourseXP = (SELECT COALESCE(SUM(lc.EarnedXP), 0)
                        FROM LESSON_COMPLETION lc
                        JOIN LESSON l ON l.LessonID = lc.LessonID
                        WHERE lc.LearnerID = NEW.LearnerID AND l.CourseID = NEW.CourseID);
END$$

-- TotalXP can't be typed in either. A new learner has no enrolment yet, so it starts at 0;
-- every UPDATE of LEARNER (step 2 of rule_RecalcXP included) sets it to SUM(CourseXP).
CREATE TRIGGER trg_LEARNER_BeforeInsert_XP
BEFORE INSERT ON LEARNER
FOR EACH ROW
BEGIN
    SET NEW.TotalXP = 0;
END$$

CREATE TRIGGER trg_LEARNER_BeforeUpdate_XP
BEFORE UPDATE ON LEARNER
FOR EACH ROW
BEGIN
    SET NEW.TotalXP = (SELECT COALESCE(SUM(CourseXP), 0)
                       FROM COURSE_ENROLLMENT
                       WHERE LearnerID = NEW.UserID);
END$$

DELIMITER ;
