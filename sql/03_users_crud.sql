-- Part 2.1: Stored procedure to insert/update/delete
USE DuolingoDB;
DROP PROCEDURE IF EXISTS sp_InsertUser;
DROP PROCEDURE IF EXISTS sp_UpdateUser;
DROP PROCEDURE IF EXISTS sp_DeleteUser;

DELIMITER $$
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
    -- stub, real logic by 01/12
    SELECT 0 AS NewUserID;
END$$

CREATE PROCEDURE sp_UpdateUser(
    IN p_UserID    INT,
    IN p_Username  VARCHAR(30),
    IN p_Email     VARCHAR(254),
    IN p_Password  VARCHAR(100),
    IN p_FirstName VARCHAR(50),
    IN p_LastName  VARCHAR(50),
    IN p_JoinDate  DATE)
BEGIN
    -- stub, real logic by 01/12
END$$

CREATE PROCEDURE sp_DeleteUser(
    IN p_UserID INT)
BEGIN
    -- stub, real logic by 01/12
END$$

DELIMITER ;
