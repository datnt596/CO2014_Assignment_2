-- 2.3a: literal substring search; role membership includes overlapping roles.
-- NULL/blank controls default to all / username / asc. XP NULLs sort last.
-- Full names are read in Vietnamese order, LastName + ' ' + FirstName, as in the leaderboard (2.3b).
USE DuolingoDB;
DROP PROCEDURE IF EXISTS sp_SearchUsers;
DELIMITER $$
CREATE PROCEDURE sp_SearchUsers(
    IN p_Keyword VARCHAR(254), IN p_Role VARCHAR(20),
    IN p_FromDate DATE, IN p_ToDate DATE,
    IN p_SortBy VARCHAR(20), IN p_SortDir VARCHAR(4))
READS SQL DATA
BEGIN
    DECLARE v_Keyword VARCHAR(254);
    DECLARE v_Role VARCHAR(20);
    DECLARE v_Sort VARCHAR(20);
    DECLARE v_Dir VARCHAR(4);
    SET v_Keyword = NULLIF(TRIM(p_Keyword), '');
    SET v_Role = COALESCE(NULLIF(LOWER(TRIM(p_Role)), ''), 'all');
    SET v_Sort = COALESCE(NULLIF(LOWER(TRIM(p_SortBy)), ''), 'username');
    SET v_Dir = COALESCE(NULLIF(LOWER(TRIM(p_SortDir)), ''), 'asc');
    IF v_Role NOT IN ('all','learner','instructor','both') THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=50301, MESSAGE_TEXT='Invalid role filter.';
    END IF;
    IF v_Sort NOT IN ('name','username','email','join_date','xp') THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=50302, MESSAGE_TEXT='Invalid sort field.';
    END IF;
    IF v_Dir NOT IN ('asc','desc') THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=50303, MESSAGE_TEXT='Invalid sort direction.';
    END IF;
    IF p_FromDate > p_ToDate THEN
        SIGNAL SQLSTATE '45000' SET MYSQL_ERRNO=50304, MESSAGE_TEXT='From date must not exceed to date.';
    END IF;
    SELECT u.UserID, u.Username, u.Email, u.FirstName, u.LastName, u.JoinDate,
           l.UserID IS NOT NULL AS IsLearner, i.UserID IS NOT NULL AS IsInstructor,
           CASE WHEN l.UserID IS NOT NULL AND i.UserID IS NOT NULL THEN 'both'
                WHEN l.UserID IS NOT NULL THEN 'learner'
                WHEN i.UserID IS NOT NULL THEN 'instructor' ELSE 'unassigned' END AS Role,
           l.TotalXP
    FROM USERS u
    LEFT JOIN LEARNER l ON l.UserID=u.UserID
    LEFT JOIN INSTRUCTOR i ON i.UserID=u.UserID
    WHERE (v_Keyword IS NULL OR LOCATE(v_Keyword,u.Username)>0
           OR LOCATE(v_Keyword,u.Email)>0
           OR LOCATE(v_Keyword,CONCAT(u.LastName,' ',u.FirstName))>0)
      AND (v_Role='all' OR (v_Role='learner' AND l.UserID IS NOT NULL)
           OR (v_Role='instructor' AND i.UserID IS NOT NULL)
           OR (v_Role='both' AND l.UserID IS NOT NULL AND i.UserID IS NOT NULL))
      AND (p_FromDate IS NULL OR u.JoinDate>=p_FromDate)
      AND (p_ToDate IS NULL OR u.JoinDate<=p_ToDate)
    ORDER BY
      CASE WHEN v_Sort='xp' THEN l.TotalXP IS NULL ELSE 0 END,
      CASE WHEN v_Dir='asc' THEN CASE v_Sort WHEN 'username' THEN u.Username WHEN 'email' THEN u.Email WHEN 'name' THEN u.FirstName END END ASC,
      CASE WHEN v_Dir='desc' THEN CASE v_Sort WHEN 'username' THEN u.Username WHEN 'email' THEN u.Email WHEN 'name' THEN u.FirstName END END DESC,
      CASE WHEN v_Sort='name' AND v_Dir='asc' THEN u.LastName END ASC,
      CASE WHEN v_Sort='name' AND v_Dir='desc' THEN u.LastName END DESC,
      CASE WHEN v_Sort='join_date' AND v_Dir='asc' THEN u.JoinDate END ASC,
      CASE WHEN v_Sort='join_date' AND v_Dir='desc' THEN u.JoinDate END DESC,
      CASE WHEN v_Sort='xp' AND v_Dir='asc' THEN l.TotalXP END ASC,
      CASE WHEN v_Sort='xp' AND v_Dir='desc' THEN l.TotalXP END DESC,
      u.UserID ASC;
END$$
DELIMITER ;
