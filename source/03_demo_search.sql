-- Simulation only: disposable DuolingoDB. See docs/SIMULATION.md.
USE DuolingoDB;
CALL sp_SearchUsers(@tag,'all',NULL,NULL,'username','asc'); -- đúng 3 user, không trùng dual-role
CALL sp_SearchUsers(@tag,'learner',NULL,NULL,'name','asc'); -- a,c
CALL sp_SearchUsers(@tag,'instructor',NULL,NULL,'name','asc'); -- b,c
CALL sp_SearchUsers(@tag,'both',NULL,NULL,'xp','desc'); -- c
CALL sp_SearchUsers(@tag,'all',CURDATE()-INTERVAL 10 DAY,CURDATE()-INTERVAL 10 DAY,'join_date','asc'); -- 3
CALL sp_SearchUsers('%','all',NULL,NULL,'username','asc'); -- % là ký tự literal
CALL sp_SearchUsers(CONCAT('absent_',@tag),'all',NULL,NULL,'email','asc'); -- rỗng
