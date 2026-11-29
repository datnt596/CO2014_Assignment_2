-- Simulation only: disposable DuolingoDB. See docs/SIMULATION.md.
USE DuolingoDB;
START TRANSACTION;
SET @tag = LEFT(REPLACE(UUID(),'-',''),12);
INSERT INTO USERS(Username,Email,PasswordHash,FirstName,LastName,JoinDate)
VALUES(CONCAT('sim_a_',@tag),CONCAT('a_',@tag,'@example.com'),SHA2('demo',256),'Minh','Nguyen',CURDATE()-INTERVAL 10 DAY);
SET @a = LAST_INSERT_ID();
INSERT INTO LEARNER(UserID) VALUES(@a);
INSERT INTO USERS(Username,Email,PasswordHash,FirstName,LastName,JoinDate)
VALUES(CONCAT('sim_b_',@tag),CONCAT('b_',@tag,'@example.com'),SHA2('demo',256),'Linh','Tran',CURDATE()-INTERVAL 10 DAY);
SET @b = LAST_INSERT_ID();
INSERT INTO INSTRUCTOR(UserID,SchoolName) VALUES(@b,'Demo School');
INSERT INTO USERS(Username,Email,PasswordHash,FirstName,LastName,JoinDate)
VALUES(CONCAT('sim_c_',@tag),CONCAT('c_',@tag,'@example.com'),SHA2('demo',256),'An','Le',CURDATE()-INTERVAL 10 DAY);
SET @c = LAST_INSERT_ID();
INSERT INTO LEARNER(UserID) VALUES(@c);
INSERT INTO INSTRUCTOR(UserID,SchoolName) VALUES(@c,'Demo School');
INSERT INTO COURSE(Title,SourceLanguage,TargetLanguage)
VALUES(CONCAT('Simulation ',@tag),'Vietnamese','English');
SET @course = LAST_INSERT_ID();
INSERT INTO UNIT(CourseID,UnitNumber,UnitTitle,LearningObjective)
VALUES(@course,1,'Demo Unit','Practice basic vocabulary');
INSERT INTO LESSON(Title,LessonOrder,CourseID,UnitNumber) VALUES('Day 1',1,@course,1);
SET @l1 = LAST_INSERT_ID();
INSERT INTO LESSON(Title,LessonOrder,CourseID,UnitNumber) VALUES('Day 2',2,@course,1);
SET @l2 = LAST_INSERT_ID();
INSERT INTO LESSON(Title,LessonOrder,CourseID,UnitNumber) VALUES('Day 3',3,@course,1);
SET @l3 = LAST_INSERT_ID();
INSERT INTO LESSON(Title,LessonOrder,CourseID,UnitNumber) VALUES('Extra today',4,@course,1);
SET @l4 = LAST_INSERT_ID();
INSERT INTO COURSE_ENROLLMENT(LearnerID,CourseID,EnrolledDate)
VALUES(@a,@course,CURDATE()-INTERVAL 10 DAY),(@c,@course,CURDATE()-INTERVAL 10 DAY);
INSERT INTO LESSON_COMPLETION(LearnerID,LessonID,CompletedAt,EarnedXP,Accuracy)
VALUES(@a,@l1,CURDATE()-INTERVAL 2 DAY,2,95),
      (@a,@l2,CURDATE()-INTERVAL 1 DAY,20,90),
      (@a,@l3,NOW(),100,100),(@a,@l4,NOW(),0,100);
-- Giữ transaction mở cho bước 4–6; không gọi CRUD có COMMIT trong transaction này.
