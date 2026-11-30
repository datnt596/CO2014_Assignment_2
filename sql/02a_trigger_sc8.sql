USE DuolingoDB;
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

DELIMITER ;
