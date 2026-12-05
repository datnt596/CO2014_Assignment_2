-- 2.2.1  SC8: a learner completes a lesson only after enrolling in its course,
--        and only after completing the lesson's prerequisite.
-- Every statement that could break SC8, and what stops it:
--   INSERT LESSON_COMPLETION              rule_LessonCompletion_SC8               50201-50204
--   UPDATE LESSON_COMPLETION  new values  rule_LessonCompletion_SC8               50201-50204
--                             old values  rule_LessonCompletion_Removal_SC8       50207 (learner or lesson changed)
--   DELETE LESSON_COMPLETION              rule_LessonCompletion_Removal_SC8       50207
--   UPDATE COURSE_ENROLLMENT              trg_COURSE_ENROLLMENT_BeforeUpdate_SC8  50205, 50208
--   DELETE COURSE_ENROLLMENT              trg_COURSE_ENROLLMENT_BeforeDelete      50205
--   UPDATE LESSON  new prerequisite       trg_LESSON_BeforeUpdate_PrereqSC8       50206
--                  another course         trg_LESSON_BeforeUpdate_CourseSC8       50209
--   DELETE LESSON                         FK_LESSON_COMPLETION_LESSON (no cascade)
--   INSERT COURSE_ENROLLMENT / INSERT LESSON can't break SC8: nothing is completed yet.
-- Notes
--   * Doing a lesson again updates its row, so CompletedAt is the latest attempt: SC8 checks
--     that the prerequisite is completed, not which CompletedAt is earlier.
--   * Triggers run row by row: to delete several completions in one statement, delete the
--     later lessons first (e.g. ORDER BY LessonID DESC).
USE DuolingoDB;

DROP TRIGGER IF EXISTS trg_LESSON_COMPLETION_BeforeInsert;
DROP TRIGGER IF EXISTS trg_LESSON_COMPLETION_BeforeUpdate;
DROP TRIGGER IF EXISTS trg_LESSON_COMPLETION_BeforeDelete;
DROP TRIGGER IF EXISTS trg_COURSE_ENROLLMENT_BeforeUpdate_SC8;
DROP TRIGGER IF EXISTS trg_COURSE_ENROLLMENT_BeforeDelete;
DROP TRIGGER IF EXISTS trg_LESSON_BeforeUpdate_PrereqSC8;
DROP TRIGGER IF EXISTS trg_LESSON_BeforeUpdate_CourseSC8;
DROP PROCEDURE IF EXISTS rule_LessonCompletion_SC8;
DROP PROCEDURE IF EXISTS rule_LessonCompletion_Removal_SC8;

DELIMITER $$
CREATE PROCEDURE rule_LessonCompletion_SC8(
    IN p_learner_id   INT,
    IN p_lesson_id    INT,
    IN p_completed_at DATETIME
)
BEGIN
    DECLARE v_msg           VARCHAR(128);
    DECLARE v_course_id     INT;
    DECLARE v_prereq_id     INT;
    DECLARE v_lesson_title  VARCHAR(100);
    DECLARE v_prereq_title  VARCHAR(100);
    DECLARE v_enrolled_date DATE;
    DECLARE v_prereq_done   INT DEFAULT 0;

    IF p_completed_at > NOW() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'CompletedAt cannot be in the future (SC8).',
                MYSQL_ERRNO = 50201;
    END IF;

    SELECT CourseID, PrerequisiteLessonID, Title
      INTO v_course_id, v_prereq_id, v_lesson_title
      FROM LESSON
     WHERE LessonID = p_lesson_id;

    IF v_course_id IS NULL THEN
        SET v_msg = LEFT(CONCAT('Lesson ', p_lesson_id, ' does not exist (SC8).'), 128);
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50202;
    END IF;

    SELECT EnrolledDate
      INTO v_enrolled_date
      FROM COURSE_ENROLLMENT
     WHERE LearnerID = p_learner_id AND CourseID = v_course_id;

    IF v_enrolled_date IS NULL THEN
        SET v_msg = LEFT(CONCAT('Learner ', p_learner_id,
            ' is not enrolled in course ', v_course_id, ' (SC8).'), 128);
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50202;
    END IF;

    IF DATE(p_completed_at) < v_enrolled_date THEN
        SET v_msg = LEFT(CONCAT('CompletedAt ', DATE(p_completed_at),
            ' is before EnrolledDate ', v_enrolled_date, ' (SC8).'), 128);
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50203;
    END IF;

    IF v_prereq_id IS NOT NULL THEN
        SELECT COUNT(*)
          INTO v_prereq_done
          FROM LESSON_COMPLETION
         WHERE LearnerID = p_learner_id AND LessonID = v_prereq_id;

        IF v_prereq_done = 0 THEN
            SELECT Title INTO v_prereq_title FROM LESSON WHERE LessonID = v_prereq_id;
            SET v_msg = LEFT(CONCAT('Prerequisite "', IFNULL(v_prereq_title, v_prereq_id),
                '" must be completed before "', IFNULL(v_lesson_title, p_lesson_id), '" (SC8).'), 128);
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50204;
        END IF;
    END IF;
END$$

-- A completion goes away: DELETE, or an UPDATE that moves it to another learner or lesson.
-- Refuse while the same learner has completed a lesson that needs it as prerequisite,
-- counting the moved row itself (lesson 8 moved to lesson 9, which needs lesson 8).
CREATE PROCEDURE rule_LessonCompletion_Removal_SC8(
    IN p_learner_id     INT,
    IN p_lesson_id      INT,
    IN p_new_learner_id INT,    -- where an UPDATE moves the row; NULL for DELETE
    IN p_new_lesson_id  INT
)
BEGIN
    DECLARE v_msg   VARCHAR(128);
    DECLARE v_needs INT DEFAULT 0;

    SELECT COUNT(*)
      INTO v_needs
      FROM LESSON l
     WHERE l.PrerequisiteLessonID = p_lesson_id
       AND (EXISTS (SELECT 1
                      FROM LESSON_COMPLETION lc
                     WHERE lc.LearnerID = p_learner_id AND lc.LessonID = l.LessonID)
            OR (l.LessonID = p_new_lesson_id AND p_new_learner_id = p_learner_id));

    IF v_needs > 0 THEN
        SET v_msg = LEFT(CONCAT('Cannot remove lesson ', p_lesson_id, ' from learner ', p_learner_id,
            ': ', v_needs, ' completed lesson(s) need it (SC8).'), 128);
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50207;
    END IF;
END$$

CREATE TRIGGER trg_LESSON_COMPLETION_BeforeInsert
BEFORE INSERT ON LESSON_COMPLETION
FOR EACH ROW
BEGIN
    CALL rule_LessonCompletion_SC8(NEW.LearnerID, NEW.LessonID, NEW.CompletedAt);
END$$

CREATE TRIGGER trg_LESSON_COMPLETION_BeforeUpdate
BEFORE UPDATE ON LESSON_COMPLETION
FOR EACH ROW
BEGIN
    CALL rule_LessonCompletion_SC8(NEW.LearnerID, NEW.LessonID, NEW.CompletedAt);
    -- Moved to another learner or lesson: for the old pair this works like a DELETE
    IF NEW.LearnerID <> OLD.LearnerID OR NEW.LessonID <> OLD.LessonID THEN
        CALL rule_LessonCompletion_Removal_SC8(OLD.LearnerID, OLD.LessonID, NEW.LearnerID, NEW.LessonID);
    END IF;
END$$

-- Deleting a user removes their completions by cascade, which skips this trigger
CREATE TRIGGER trg_LESSON_COMPLETION_BeforeDelete
BEFORE DELETE ON LESSON_COMPLETION
FOR EACH ROW
BEGIN
    CALL rule_LessonCompletion_Removal_SC8(OLD.LearnerID, OLD.LessonID, NULL, NULL);
END$$

-- Cascade delete on USERS skips triggers, so deleting a user won't hit this
CREATE TRIGGER trg_COURSE_ENROLLMENT_BeforeDelete
BEFORE DELETE ON COURSE_ENROLLMENT
FOR EACH ROW
BEGIN
    DECLARE v_msg VARCHAR(128);
    DECLARE v_cnt INT DEFAULT 0;

    SELECT COUNT(*)
      INTO v_cnt
      FROM LESSON_COMPLETION lc
      JOIN LESSON l ON l.LessonID = lc.LessonID
     WHERE lc.LearnerID = OLD.LearnerID AND l.CourseID = OLD.CourseID;

    IF v_cnt > 0 THEN
        SET v_msg = LEFT(CONCAT('Cannot unenroll learner ', OLD.LearnerID,
            ' from course ', OLD.CourseID, ': ', v_cnt, ' lesson(s) completed (SC8).'), 128);
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50205;
    END IF;
END$$

-- The enrolment of completed lessons can't move to another learner or course (same rule
-- as the DELETE above), and EnrolledDate can't move after the first completed lesson.
CREATE TRIGGER trg_COURSE_ENROLLMENT_BeforeUpdate_SC8
BEFORE UPDATE ON COURSE_ENROLLMENT
FOR EACH ROW
BEGIN
    DECLARE v_msg   VARCHAR(128);
    DECLARE v_cnt   INT DEFAULT 0;
    DECLARE v_first DATETIME;

    SELECT COUNT(*), MIN(lc.CompletedAt)
      INTO v_cnt, v_first
      FROM LESSON_COMPLETION lc
      JOIN LESSON l ON l.LessonID = lc.LessonID
     WHERE lc.LearnerID = OLD.LearnerID AND l.CourseID = OLD.CourseID;

    IF v_cnt > 0 AND (NEW.LearnerID <> OLD.LearnerID OR NEW.CourseID <> OLD.CourseID) THEN
        SET v_msg = LEFT(CONCAT('Cannot move the enrolment of learner ', OLD.LearnerID,
            ' in course ', OLD.CourseID, ': ', v_cnt, ' lesson(s) completed (SC8).'), 128);
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50205;
    END IF;

    IF NEW.EnrolledDate > DATE(v_first) THEN
        SET v_msg = LEFT(CONCAT('EnrolledDate ', NEW.EnrolledDate,
            ' is after the first completed lesson on ', DATE(v_first), ' (SC8).'), 128);
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50208;
    END IF;
END$$

CREATE TRIGGER trg_LESSON_BeforeUpdate_PrereqSC8
BEFORE UPDATE ON LESSON
FOR EACH ROW
BEGIN
    DECLARE v_msg     VARCHAR(128);
    DECLARE v_missing INT DEFAULT 0;

    IF NEW.PrerequisiteLessonID IS NOT NULL
       AND (OLD.PrerequisiteLessonID IS NULL OR NEW.PrerequisiteLessonID <> OLD.PrerequisiteLessonID) THEN
        SELECT COUNT(*)
          INTO v_missing
          FROM LESSON_COMPLETION lc
         WHERE lc.LessonID = NEW.LessonID
           AND NOT EXISTS (
               SELECT 1
                 FROM LESSON_COMPLETION pr
                WHERE pr.LearnerID = lc.LearnerID
                  AND pr.LessonID = NEW.PrerequisiteLessonID
           );

        IF v_missing > 0 THEN
            SET v_msg = LEFT(CONCAT('Cannot set prereq ', NEW.PrerequisiteLessonID,
                ' on lesson ', NEW.LessonID, ': ', v_missing, ' learner(s) lack it (SC8).'), 128);
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50206;
        END IF;
    END IF;
END$$

-- A lesson that learners completed can't move to another course: those completions
-- would belong to a course the learners may not be enrolled in.
CREATE TRIGGER trg_LESSON_BeforeUpdate_CourseSC8
BEFORE UPDATE ON LESSON
FOR EACH ROW
BEGIN
    DECLARE v_msg VARCHAR(128);
    DECLARE v_cnt INT DEFAULT 0;

    IF NEW.CourseID <> OLD.CourseID THEN
        SELECT COUNT(*)
          INTO v_cnt
          FROM LESSON_COMPLETION
         WHERE LessonID = OLD.LessonID;

        IF v_cnt > 0 THEN
            SET v_msg = LEFT(CONCAT('Cannot move lesson ', OLD.LessonID, ' to course ', NEW.CourseID,
                ': ', v_cnt, ' learner(s) completed it (SC8).'), 128);
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50209;
        END IF;
    END IF;
END$$

DELIMITER ;
