-- Part 2.4b: fn_CourseProgress(learner, course) = % of the course's lessons
-- the learner has completed (0.00 - 100.00).
-- A cursor walks the lessons of the course in order (unit, then lesson order);
-- the LEFT JOIN tells whether this learner finished each one.
-- Errors (MYSQL_ERRNO 5042x, SQLSTATE 45000):
--   50421 learner id is NULL            50422 course id is NULL
--   50423 learner does not exist        50424 course does not exist
--   50425 learner not enrolled          50426 course has no lessons
USE DuolingoDB;
DROP FUNCTION IF EXISTS fn_CourseProgress;

DELIMITER $$
CREATE FUNCTION fn_CourseProgress(p_LearnerID INT, p_CourseID INT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_msg       VARCHAR(128);
    DECLARE v_title     VARCHAR(100);
    DECLARE v_lesson    INT;
    DECLARE v_finished  TINYINT DEFAULT 0;
    DECLARE v_done      INT DEFAULT 0;
    DECLARE v_total     INT DEFAULT 0;
    DECLARE v_completed INT DEFAULT 0;

    DECLARE cur_lessons CURSOR FOR
        SELECT ls.LessonID, (lc.LessonID IS NOT NULL)
        FROM LESSON ls
        LEFT JOIN LESSON_COMPLETION lc
               ON lc.LessonID = ls.LessonID AND lc.LearnerID = p_LearnerID
        WHERE ls.CourseID = p_CourseID
        ORDER BY ls.UnitNumber, ls.LessonOrder;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    -- ---- input validation ----
    IF p_LearnerID IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'LearnerID is required (got NULL).', MYSQL_ERRNO = 50421;
    END IF;
    IF p_CourseID IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'CourseID is required (got NULL).', MYSQL_ERRNO = 50422;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM LEARNER WHERE UserID = p_LearnerID) THEN
        SET v_msg = LEFT(CONCAT('Learner ', p_LearnerID, ' does not exist.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50423;
    END IF;

    -- MAX() always returns one row, so a missing course does not fire the NOT FOUND handler
    SELECT MAX(Title) INTO v_title FROM COURSE WHERE CourseID = p_CourseID;
    IF v_title IS NULL THEN
        SET v_msg = LEFT(CONCAT('Course ', p_CourseID, ' does not exist.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50424;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM COURSE_ENROLLMENT
                   WHERE LearnerID = p_LearnerID AND CourseID = p_CourseID) THEN
        SET v_msg = LEFT(CONCAT('Learner ', p_LearnerID, ' is not enrolled in course "',
                                v_title, '".'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50425;
    END IF;

    -- ---- count lessons with a cursor ----
    SET v_done = 0;
    OPEN cur_lessons;
    lesson_loop: LOOP
        FETCH cur_lessons INTO v_lesson, v_finished;
        IF v_done = 1 THEN
            LEAVE lesson_loop;
        END IF;
        SET v_total = v_total + 1;
        IF v_finished = 1 THEN
            SET v_completed = v_completed + 1;
        END IF;
    END LOOP;
    CLOSE cur_lessons;

    IF v_total = 0 THEN
        SET v_msg = LEFT(CONCAT('Course "', v_title, '" has no lessons yet, progress is undefined.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50426;
    END IF;

    RETURN ROUND(v_completed * 100 / v_total, 2);
END$$
DELIMITER ;
