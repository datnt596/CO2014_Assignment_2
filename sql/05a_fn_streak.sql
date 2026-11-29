-- 2.4a: reflects current completion records, not overwritten replay history.
USE DuolingoDB;
DROP FUNCTION IF EXISTS fn_CurrentStreak;
DELIMITER $$
CREATE FUNCTION fn_CurrentStreak(p_UserID INT) RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_Done BOOLEAN DEFAULT FALSE;
    DECLARE v_Date DATE;
    DECLARE v_Expected DATE DEFAULT (CURDATE());
    DECLARE v_Count INT DEFAULT 0;
    DECLARE activity CURSOR FOR
        SELECT DISTINCT DATE(CompletedAt) FROM LESSON_COMPLETION
        WHERE LearnerID=p_UserID AND CompletedAt < CURDATE() + INTERVAL 1 DAY
        ORDER BY DATE(CompletedAt) DESC;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_Done=TRUE;
    IF p_UserID IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=50401, MESSAGE_TEXT='User ID is required.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM USERS WHERE UserID=p_UserID) THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=50402, MESSAGE_TEXT='User does not exist.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM LEARNER WHERE UserID=p_UserID) THEN
        RETURN NULL;
    END IF;
    OPEN activity;
    streak_loop: LOOP
        FETCH activity INTO v_Date;
        IF v_Done OR v_Date<>v_Expected THEN LEAVE streak_loop; END IF;
        SET v_Count=v_Count+1;
        SET v_Expected=v_Expected - INTERVAL 1 DAY;
    END LOOP;
    CLOSE activity;
    RETURN v_Count;
END$$
DELIMITER ;
