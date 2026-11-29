USE DuolingoDB;
CALL sp_SearchUsers(NULL,'all',CURDATE(),CURDATE()-INTERVAL 1 DAY,'username','asc'); -- 50304
