USE DuolingoDB;
SET @unknown_id = (SELECT COALESCE(MIN(UserID), 0) - 1 FROM USERS);
SELECT fn_CurrentStreak(@unknown_id); -- expected 50402
