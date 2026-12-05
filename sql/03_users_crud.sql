-- 2.1: insert / update / delete a user (USERS + its LEARNER and/or INSTRUCTOR row).
-- Inputs are checked here first so the app shows a clear message (errors 50101-50115);
-- the CHECKs and triggers in 01_schema still apply.
USE DuolingoDB;
DROP PROCEDURE IF EXISTS sp_InsertUser;
DROP PROCEDURE IF EXISTS sp_UpdateUser;
DROP PROCEDURE IF EXISTS sp_DeleteUser;

DELIMITER $$
-- New user with one or both roles, in one transaction; returns NewUserID
CREATE PROCEDURE sp_InsertUser(
    IN p_Username     VARCHAR(30),
    IN p_Email        VARCHAR(254),
    IN p_Password     VARCHAR(100),
    IN p_FirstName    VARCHAR(50),
    IN p_LastName     VARCHAR(50),
    IN p_JoinDate     DATE,
    IN p_IsLearner    BOOLEAN,
    IN p_IsInstructor BOOLEAN,
    IN p_SchoolName   VARCHAR(150),
    IN p_Department   VARCHAR(100))
BEGIN
    DECLARE v_msg VARCHAR(128);
    DECLARE v_id  INT;

    -- on error: roll back, then pass the error on
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- trim; blank school / department -> NULL, no join date -> today
    SET p_Username   = TRIM(p_Username);
    SET p_Email      = TRIM(p_Email);
    SET p_FirstName  = TRIM(p_FirstName);
    SET p_LastName   = TRIM(p_LastName);
    SET p_SchoolName = NULLIF(TRIM(p_SchoolName), '');
    SET p_Department = NULLIF(TRIM(p_Department), '');
    SET p_JoinDate   = IFNULL(p_JoinDate, CURDATE());

    IF p_Username IS NULL OR p_Username = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Username is required.', MYSQL_ERRNO = 50101;
    END IF;
    IF NOT REGEXP_LIKE(p_Username, '^[A-Za-z0-9._]{3,30}$', 'c') THEN
        SET v_msg = LEFT(CONCAT('Username "', p_Username,
            '" must be 3-30 characters: letters, digits, dot or underscore, no spaces.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50102;
    END IF;
    IF EXISTS (SELECT 1 FROM USERS WHERE Username = p_Username) THEN
        SET v_msg = LEFT(CONCAT('Username "', p_Username, '" is already taken.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50103;
    END IF;

    IF p_Email IS NULL OR p_Email = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email is required.', MYSQL_ERRNO = 50104;
    END IF;
    IF NOT REGEXP_LIKE(p_Email, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+([.][A-Za-z0-9-]+)+$')
       OR p_Email LIKE '%..%' OR p_Email LIKE '.%' OR p_Email LIKE '%.@%' THEN
        SET v_msg = LEFT(CONCAT('Email "', p_Email, '" is not valid (expected name@domain.com).'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50105;
    END IF;
    IF EXISTS (SELECT 1 FROM USERS WHERE Email = p_Email) THEN
        SET v_msg = LEFT(CONCAT('Email "', p_Email, '" is already used by another account.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50106;
    END IF;

    IF p_Password IS NULL OR CHAR_LENGTH(p_Password) < 6 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Password must be at least 6 characters.', MYSQL_ERRNO = 50107;
    END IF;

    IF p_FirstName IS NULL OR p_FirstName = '' OR p_LastName IS NULL OR p_LastName = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'First name and last name are required.', MYSQL_ERRNO = 50108;
    END IF;

    IF p_JoinDate > CURDATE() THEN
        SET v_msg = LEFT(CONCAT('Join date ', p_JoinDate, ' cannot be in the future.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50109;
    END IF;

    IF NOT IFNULL(p_IsLearner, FALSE) AND NOT IFNULL(p_IsInstructor, FALSE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A user must be a learner, an instructor, or both.', MYSQL_ERRNO = 50110;
    END IF;
    IF IFNULL(p_IsInstructor, FALSE) AND p_SchoolName IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'School name is required for an instructor.', MYSQL_ERRNO = 50111;
    END IF;

    START TRANSACTION;

    -- only the SHA-256 hash of the password is stored (SC1)
    INSERT INTO USERS (Username, Email, PasswordHash, JoinDate, FirstName, LastName)
    VALUES (p_Username, p_Email, SHA2(p_Password, 256), p_JoinDate, p_FirstName, p_LastName);
    SET v_id = LAST_INSERT_ID();

    IF IFNULL(p_IsLearner, FALSE) THEN
        INSERT INTO LEARNER (UserID) VALUES (v_id);
    END IF;
    IF IFNULL(p_IsInstructor, FALSE) THEN
        INSERT INTO INSTRUCTOR (UserID, SchoolName, Department)
        VALUES (v_id, p_SchoolName, p_Department);
    END IF;

    COMMIT;

    SELECT v_id AS NewUserID;
END$$

-- Edits the USERS row (not the roles); a blank password or NULL join date keeps the old one
CREATE PROCEDURE sp_UpdateUser(
    IN p_UserID    INT,
    IN p_Username  VARCHAR(30),
    IN p_Email     VARCHAR(254),
    IN p_Password  VARCHAR(100),
    IN p_FirstName VARCHAR(50),
    IN p_LastName  VARCHAR(50),
    IN p_JoinDate  DATE)
BEGIN
    DECLARE v_msg VARCHAR(128);

    SET p_Username  = TRIM(p_Username);
    SET p_Email     = TRIM(p_Email);
    SET p_FirstName = TRIM(p_FirstName);
    SET p_LastName  = TRIM(p_LastName);

    IF p_UserID IS NULL OR NOT EXISTS (SELECT 1 FROM USERS WHERE UserID = p_UserID) THEN
        SET v_msg = LEFT(CONCAT('User ', IFNULL(p_UserID, 'NULL'), ' does not exist.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50112;
    END IF;

    IF p_Username IS NULL OR p_Username = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Username is required.', MYSQL_ERRNO = 50101;
    END IF;
    IF NOT REGEXP_LIKE(p_Username, '^[A-Za-z0-9._]{3,30}$', 'c') THEN
        SET v_msg = LEFT(CONCAT('Username "', p_Username,
            '" must be 3-30 characters: letters, digits, dot or underscore, no spaces.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50102;
    END IF;
    IF EXISTS (SELECT 1 FROM USERS WHERE Username = p_Username AND UserID <> p_UserID) THEN
        SET v_msg = LEFT(CONCAT('Username "', p_Username, '" is already taken.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50103;
    END IF;

    IF p_Email IS NULL OR p_Email = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email is required.', MYSQL_ERRNO = 50104;
    END IF;
    IF NOT REGEXP_LIKE(p_Email, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+([.][A-Za-z0-9-]+)+$')
       OR p_Email LIKE '%..%' OR p_Email LIKE '.%' OR p_Email LIKE '%.@%' THEN
        SET v_msg = LEFT(CONCAT('Email "', p_Email, '" is not valid (expected name@domain.com).'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50105;
    END IF;
    IF EXISTS (SELECT 1 FROM USERS WHERE Email = p_Email AND UserID <> p_UserID) THEN
        SET v_msg = LEFT(CONCAT('Email "', p_Email, '" is already used by another account.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50106;
    END IF;

    IF p_Password IS NOT NULL AND p_Password <> '' AND CHAR_LENGTH(p_Password) < 6 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Password must be at least 6 characters.', MYSQL_ERRNO = 50107;
    END IF;

    IF p_FirstName IS NULL OR p_FirstName = '' OR p_LastName IS NULL OR p_LastName = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'First name and last name are required.', MYSQL_ERRNO = 50108;
    END IF;

    IF p_JoinDate > CURDATE() THEN
        SET v_msg = LEFT(CONCAT('Join date ', p_JoinDate, ' cannot be in the future.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50109;
    END IF;

    UPDATE USERS
    SET Username     = p_Username,
        Email        = p_Email,
        PasswordHash = IF(p_Password IS NULL OR p_Password = '', PasswordHash, SHA2(p_Password, 256)),
        FirstName    = p_FirstName,
        LastName     = p_LastName,
        JoinDate     = IFNULL(p_JoinDate, JoinDate)
    WHERE UserID = p_UserID;
END$$

-- Refused while the user manages a classroom or has an active subscription
CREATE PROCEDURE sp_DeleteUser(
    IN p_UserID INT)
BEGIN
    DECLARE v_msg      VARCHAR(128);
    DECLARE v_username VARCHAR(30);
    DECLARE v_league   INT;
    DECLARE v_classes  INT DEFAULT 0;

    -- on error: roll back, then pass the error on
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- MAX() gives one row (NULL) even when the user doesn't exist
    SELECT MAX(Username) INTO v_username FROM USERS WHERE UserID = p_UserID;
    IF v_username IS NULL THEN
        SET v_msg = LEFT(CONCAT('User ', IFNULL(p_UserID, 'NULL'), ' does not exist.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50113;
    END IF;

    SELECT COUNT(*) INTO v_classes FROM CLASSROOM WHERE InstructorID = p_UserID;
    IF v_classes > 0 THEN
        SET v_msg = LEFT(CONCAT('Cannot delete "', v_username, '": they still manage ', v_classes,
            ' classroom(s). Reassign or delete them first.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50114;
    END IF;

    IF EXISTS (SELECT 1 FROM SUBSCRIPTION
               WHERE LearnerID = p_UserID AND Status = 'Active' AND EndDate >= CURDATE()) THEN
        SET v_msg = LEFT(CONCAT('Cannot delete "', v_username,
            '": they have an active subscription. Cancel it first.'), 128);
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg, MYSQL_ERRNO = 50115;
    END IF;

    -- their league, re-ranked after the delete
    SELECT MAX(LeagueID) INTO v_league FROM LEARNER WHERE UserID = p_UserID;

    START TRANSACTION;

    -- follows can't cascade (see USER_FOLLOWS in 01_schema); the rest goes with the USERS row
    DELETE FROM USER_FOLLOWS WHERE FollowerID = p_UserID OR FolloweeID = p_UserID;
    DELETE FROM USERS WHERE UserID = p_UserID;

    IF v_league IS NOT NULL THEN
        CALL sp_RefreshLeagueRanks(v_league);
    END IF;

    COMMIT;
END$$

DELIMITER ;
