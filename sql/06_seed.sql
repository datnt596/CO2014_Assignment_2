-- 06: sample data, at least 5 rows per table. Run after 01-05b, so the triggers check
-- every row and fill in the XP. Dates are relative to CURDATE() / NOW(), so subscriptions,
-- streaks and this week's leagues still fit on the day of the demo.
USE DuolingoDB;

SET @week_start = DATE_SUB(CURDATE(), INTERVAL WEEKDAY(CURDATE()) DAY);   -- this Monday

/* ------------------------------------------------------------------------
   USERS  (FirstName = given name, LastName = family + middle name)
   ------------------------------------------------------------------------ */
INSERT INTO USERS (UserID, Username, Email, PasswordHash, JoinDate, FirstName, LastName) VALUES
( 1, 'minh.nguyen',  'minh.nguyen@gmail.com',       SHA2('Minh@2026', 256),   CURDATE() - INTERVAL 420 DAY, 'Minh',   'Nguyễn Văn'),
( 2, 'lan.nguyen',   'lan.nguyen@gmail.com',        SHA2('Lan@2026', 256),    CURDATE() - INTERVAL 380 DAY, 'Lan',    'Nguyễn Thị'),
( 3, 'nam.nguyen',   'nam.nguyen@hcmut.edu.vn',     SHA2('Nam@2026', 256),    CURDATE() - INTERVAL 330 DAY, 'Nam',    'Nguyễn Hoàng'),
( 4, 'bao.tran',     'bao.tran@gmail.com',          SHA2('Bao@2026', 256),    CURDATE() - INTERVAL 300 DAY, 'Bảo',    'Trần Quốc'),
( 5, 'mai.tran',     'mai.tran@yahoo.com',          SHA2('Mai@2026', 256),    CURDATE() - INTERVAL 270 DAY, 'Mai',    'Trần Thị'),
( 6, 'an.le',        'an.le@gmail.com',             SHA2('An@2026', 256),     CURDATE() - INTERVAL 240 DAY, 'An',     'Lê Hoài'),
( 7, 'huy.pham',     'huy.pham@gmail.com',          SHA2('Huy@2026', 256),    CURDATE() - INTERVAL 40 DAY,  'Huy',    'Phạm Gia'),
( 8, 'linh.pham',    'linh.pham@outlook.com',       SHA2('Linh@2026', 256),   CURDATE() - INTERVAL 200 DAY, 'Linh',   'Phạm Ngọc'),
( 9, 'tung.vo',      'tung.vo@gmail.com',           SHA2('Tung@2026', 256),   CURDATE() - INTERVAL 180 DAY, 'Tùng',   'Võ Thanh'),
(10, 'vy.dang',      'vy.dang@gmail.com',           SHA2('Vy@2026', 256),     CURDATE() - INTERVAL 150 DAY, 'Vy',     'Đặng Khánh'),
(11, 'dung.hoang',   'dung.hoang@thcsnguyendu.edu.vn', SHA2('Dung@2026', 256), CURDATE() - INTERVAL 160 DAY, 'Dũng', 'Hoàng Anh'),
(12, 'nhi.bui',      'nhi.bui@gmail.com',           SHA2('Nhi@2026', 256),    CURDATE() - INTERVAL 15 DAY,  'Nhi',    'Bùi Thảo'),
(13, 'vinh.do',      'vinh.do@gmail.com',           SHA2('Vinh@2026', 256),   CURDATE() - INTERVAL 120 DAY, 'Vinh',   'Đỗ Quang'),
(14, 'thu.nguyen',   'thu.nguyen@lehongphong.edu.vn', SHA2('Thu@2026', 256),  CURDATE() - INTERVAL 400 DAY, 'Hà',     'Nguyễn Thu'),
(15, 'khoa.truong',  'khoa.truong@hcmue.edu.vn',    SHA2('Khoa@2026', 256),   CURDATE() - INTERVAL 350 DAY, 'Khoa',   'Trương Đăng'),
(16, 'phuong.ly',    'phuong.ly@gmail.com',         SHA2('Phuong@2026', 256), CURDATE() - INTERVAL 130 DAY, 'Phương', 'Lý Minh'),
(17, 'hanh.vu',      'hanh.vu@saomai.edu.vn',       SHA2('Hanh@2026', 256),   CURDATE() - INTERVAL 90 DAY,  'Hạnh',   'Vũ Mỹ'),
(18, 'test.account', 'test.account@example.com',    SHA2('Test@2026', 256),   CURDATE() - INTERVAL 3 DAY,   'Test',   'Account');

/* ------------------------------------------------------------------------
   LEAGUE: five tiers of the current week (Monday to Sunday)
   ------------------------------------------------------------------------ */
INSERT INTO LEAGUE (LeagueID, TierName, TierOrder, WeekStartDate, WeekEndDate, MinXPToPromote) VALUES
(1, 'Bronze',   1, @week_start, DATE_ADD(@week_start, INTERVAL 6 DAY), 100),
(2, 'Silver',   2, @week_start, DATE_ADD(@week_start, INTERVAL 6 DAY), 150),
(3, 'Gold',     3, @week_start, DATE_ADD(@week_start, INTERVAL 6 DAY), 200),
(4, 'Sapphire', 4, @week_start, DATE_ADD(@week_start, INTERVAL 6 DAY), 250),
(5, 'Ruby',     5, @week_start, DATE_ADD(@week_start, INTERVAL 6 DAY), 300);

/* ------------------------------------------------------------------------
   LEARNER: TotalXP stays 0 and CurrentRank NULL here (triggers / refresh fill them).
   League members start with WeeklyXP = 0; learners 7, 12 and 18 are in no league.
   ------------------------------------------------------------------------ */
INSERT INTO LEARNER (UserID, GemsBalance, HeartsCount, CurrentStreak, DailyGoalXP, LeagueID, WeeklyXP) VALUES
( 1, 1500, 5, 7, 30, 1, 0),
( 2,  800, 4, 1, 20, 2, 0),
( 3,  900, 5, 3, 20, 1, 0),
( 4,  150, 3, 0, 10, 3, 0),
( 5,  220, 5, 0, 20, 2, 0),
( 6,  300, 5, 2, 30, 1, 0),
( 7,   50, 5, 0, 10, NULL, NULL),
( 8, 1600, 5, 1, 50, 1, 0),
( 9,  500, 2, 0, 20, 3, 0),
(10,  400, 4, 2, 20, 1, 0),
(11,  120, 5, 0, 10, 2, 0),
(12,    0, 5, 0, 10, NULL, NULL),
(13,  700, 5, 3, 30, 1, 0),
(16,  260, 5, 0, 20, 4, 0),
(18,    0, 5, 0, 10, NULL, NULL);

-- INSTRUCTOR: 11 and 16 are also learners (overlapping roles); 14, 15 and 17 only teach
INSERT INTO INSTRUCTOR (UserID, SchoolName, Department, TeacherBio, VerifiedStatus) VALUES
(11, 'THCS Nguyễn Du',                    'Toán',              'Giáo viên Toán 10 năm kinh nghiệm, thích dạy bằng trò chơi.', TRUE),
(14, 'THPT Chuyên Lê Hồng Phong',         'Tiếng Anh',         'Giáo viên tiếng Anh, chứng chỉ IELTS 8.0, phụ trách các lớp luyện nghe nói.', TRUE),
(15, 'Đại học Sư phạm TP.HCM',            'Ngôn ngữ Tây Ban Nha', 'Giảng viên tiếng Tây Ban Nha, từng học tập tại Madrid.', TRUE),
(16, 'Câu lạc bộ Cờ vua Quận 3',          NULL,                NULL,                                                          FALSE),
(17, 'Trung tâm Ngoại ngữ Sao Mai',       'Tiếng Nhật',        'Giáo viên tiếng Nhật N2, dạy học viên mới bắt đầu.',          FALSE);

/* ------------------------------------------------------------------------
   USER_FOLLOWS (follow date is after both accounts exist)
   ------------------------------------------------------------------------ */
INSERT INTO USER_FOLLOWS (FollowerID, FolloweeID, FollowedDate) VALUES
( 2,  1, CURDATE() - INTERVAL 30 DAY),
( 1,  2, CURDATE() - INTERVAL 29 DAY),
( 3,  1, CURDATE() - INTERVAL 40 DAY),
( 4,  3, CURDATE() - INTERVAL 20 DAY),
( 5,  2, CURDATE() - INTERVAL 25 DAY),
( 6,  1, CURDATE() - INTERVAL 15 DAY),
( 8,  1, CURDATE() - INTERVAL 10 DAY),
( 9,  8, CURDATE() - INTERVAL 12 DAY),
(10,  8, CURDATE() - INTERVAL 9 DAY),
( 7,  6, CURDATE() - INTERVAL 5 DAY),
(14,  2, CURDATE() - INTERVAL 10 DAY),
( 2, 14, CURDATE() - INTERVAL 20 DAY),
(16, 11, CURDATE() - INTERVAL 6 DAY);

/* ------------------------------------------------------------------------
   COURSE, UNIT (numbers 1, 2, ... in order: trigger SC6), LESSON (prerequisite before the lesson)
   ------------------------------------------------------------------------ */
INSERT INTO COURSE (CourseID, Title, SourceLanguage, TargetLanguage, Category) VALUES
(1, 'English for Vietnamese Speakers',  'Vietnamese', 'English',  'Language'),
(2, 'Japanese for Vietnamese Speakers', 'Vietnamese', 'Japanese', 'Language'),
(3, 'Spanish for English Speakers',     'English',    'Spanish',  'Language'),
(4, 'Math Foundations',                 'English',    'Math',     'Math'),
(5, 'Music Basics',                     'English',    'Music',    'Music'),
(6, 'Chess for Beginners',              'English',    'Chess',    'Chess');

INSERT INTO UNIT (CourseID, UnitNumber, UnitTitle, LearningObjective, GuidebookText) VALUES
(1, 1, 'Greetings and Basics',   'Greet people, introduce yourself and count to twenty.',
       'Use "Hello" in the morning and "Hi" with friends. Practise numbers by counting objects around you.'),
(1, 2, 'Daily Life',             'Talk about your family and order food in a restaurant.', NULL),
(2, 1, 'Hiragana Basics',        'Read the first hiragana characters and use simple greetings.',
       'Hiragana has 46 basic characters. Start with the five vowels: a, i, u, e, o.'),
(2, 2, 'Everyday Phrases',       'Thank people, apologise and ask simple questions.', NULL),
(3, 1, 'Primeros Pasos',         'Say hello, count and describe your family in Spanish.', NULL),
(4, 1, 'Counting and Numbers',   'Count to one hundred and add small numbers.',
       'Group objects in tens to count faster.'),
(5, 1, 'Reading Notes',          'Read notes on the staff and keep a steady rhythm.', NULL),
(6, 1, 'The Board and Pieces',   'Set up the chessboard and move every piece correctly.', NULL);

INSERT INTO LESSON (LessonID, Title, LessonOrder, BaseXPReward, LessonType, CourseID, UnitNumber, PrerequisiteLessonID) VALUES
-- Course 1: one chain 1 -> 2 -> 3 -> 4 -> 5 -> 6
( 1, 'Hello and Goodbye',      1, 10, 'Standard', 1, 1, NULL),
( 2, 'Introducing Yourself',   2, 10, 'Standard', 1, 1, 1),
( 3, 'Numbers 1-20',           3, 15, 'Practice', 1, 1, 2),
( 4, 'Family Members',         1, 15, 'Standard', 1, 2, 3),
( 5, 'Ordering Food',          2, 20, 'Story',    1, 2, 4),
( 6, 'Unit 2 Review',          3, 20, 'Review',   1, 2, 5),
-- Course 2: lessons 7 and 8 start paths, 9 needs 8, 10 needs 9
( 7, 'Hiragana: Vowels',       1, 10, 'Standard', 2, 1, NULL),
( 8, 'Greetings: Konnichiwa',  2, 10, 'Standard', 2, 1, NULL),
( 9, 'Self Introduction',      3, 15, 'Practice', 2, 1, 8),
(10, 'Thank You and Sorry',    1, 15, 'Standard', 2, 2, 9),
-- Course 3
(11, 'Hola y Adiós',           1, 10, 'Standard', 3, 1, NULL),
(12, 'Los Números',            2, 10, 'Practice', 3, 1, 11),
(13, 'La Familia',             3, 15, 'Story',    3, 1, 12),
-- Course 4
(14, 'Counting to 100',        1, 10, 'Standard', 4, 1, NULL),
(15, 'Addition Basics',        2, 15, 'Practice', 4, 1, 14),
-- Course 5
(16, 'Meet the Staff',         1, 10, 'Standard', 5, 1, NULL),
(17, 'Rhythm Basics',          2, 15, 'Practice', 5, 1, 16),
-- Course 6
(18, 'The Chessboard',         1, 10, 'Standard', 6, 1, NULL),
(19, 'How Pieces Move',        2, 15, 'Standard', 6, 1, 18),
(20, 'Checkmate in One',       3, 20, 'Practice', 6, 1, 19);

/* ------------------------------------------------------------------------
   SHOP_ITEM: all four categories
   ------------------------------------------------------------------------ */
INSERT INTO SHOP_ITEM (ItemID, ItemName, Category, GemCost, MaxEquipLimit) VALUES
(1, 'Streak Freeze',           'Power-up', 200, 2),
(2, 'Heart Refill',            'Hearts',   350, 0),
(3, 'Double XP Boost',         'Boost',    100, 0),
(4, 'Super Duo Outfit',        'Outfit',  1000, 1),
(5, 'Duo Sunglasses',          'Outfit',   500, 1),
(6, 'Weekend Amulet',          'Power-up', 450, 1),
(7, 'Streak Repair',           'Power-up', 300, 0);

/* ------------------------------------------------------------------------
   SUBSCRIPTION: Active (today inside the period), Expired and Cancelled
   ------------------------------------------------------------------------ */
INSERT INTO SUBSCRIPTION (SubscriptionID, LearnerID, PlanType, Price, StartDate, EndDate, Status) VALUES
(1,  8, 'Annual',  83.99,  CURDATE() - INTERVAL 100 DAY, CURDATE() + INTERVAL 265 DAY, 'Active'),
(2,  1, 'Monthly', 12.99,  CURDATE() - INTERVAL 10 DAY,  CURDATE() + INTERVAL 20 DAY,  'Active'),
(3, 10, 'Monthly', 12.99,  CURDATE() - INTERVAL 90 DAY,  CURDATE() - INTERVAL 60 DAY,  'Expired'),
(4, 13, 'Family', 119.99,  CURDATE() - INTERVAL 400 DAY, CURDATE() - INTERVAL 35 DAY,  'Expired'),
(5,  3, 'Annual',  83.99,  CURDATE() - INTERVAL 200 DAY, CURDATE() + INTERVAL 165 DAY, 'Cancelled');

/* ------------------------------------------------------------------------
   COURSE_ENROLLMENT: CourseXP is filled by the trigger
   ------------------------------------------------------------------------ */
INSERT INTO COURSE_ENROLLMENT (LearnerID, CourseID, EnrolledDate) VALUES
( 1, 1, CURDATE() - INTERVAL 60 DAY), ( 1, 2, CURDATE() - INTERVAL 30 DAY), ( 1, 4, CURDATE() - INTERVAL 40 DAY),
( 2, 1, CURDATE() - INTERVAL 50 DAY), ( 2, 4, CURDATE() - INTERVAL 35 DAY), ( 2, 5, CURDATE() - INTERVAL 20 DAY),
( 3, 1, CURDATE() - INTERVAL 45 DAY), ( 3, 6, CURDATE() - INTERVAL 25 DAY),
( 4, 1, CURDATE() - INTERVAL 40 DAY), ( 4, 6, CURDATE() - INTERVAL 30 DAY),
( 5, 1, CURDATE() - INTERVAL 35 DAY), ( 5, 4, CURDATE() - INTERVAL 30 DAY),
( 6, 1, CURDATE() - INTERVAL 30 DAY), ( 6, 3, CURDATE() - INTERVAL 15 DAY),
( 7, 1, CURDATE() - INTERVAL 10 DAY),
( 8, 2, CURDATE() - INTERVAL 28 DAY), ( 8, 3, CURDATE() - INTERVAL 20 DAY),
( 9, 2, CURDATE() - INTERVAL 25 DAY), ( 9, 3, CURDATE() - INTERVAL 18 DAY),
(10, 2, CURDATE() - INTERVAL 20 DAY), (10, 5, CURDATE() - INTERVAL 12 DAY),
(11, 3, CURDATE() - INTERVAL 22 DAY),
(13, 3, CURDATE() - INTERVAL 14 DAY), (13, 6, CURDATE() - INTERVAL 10 DAY),
(16, 4, CURDATE() - INTERVAL 15 DAY);

/* ------------------------------------------------------------------------
   CLASSROOM and CLASSROOM_ENROLLMENT (all members already enrolled in the course)
   ------------------------------------------------------------------------ */
INSERT INTO CLASSROOM (ClassroomID, ClassName, ClassCode, PrivacySetting, InstructorID, CourseID) VALUES
(1, 'English A1 - Cô Hà',        'ENGA1HA26', 'Public',  14, 1),
(2, 'Japanese N5 Buổi tối',      'JPN5NIGHT', 'Private', 14, 2),
(3, 'Spanish Starters',          'SPAN2026',  'Public',  15, 3),
(4, 'Chess Club Quận 3',         'CHESS101',  'Private', 16, 6),
(5, 'Toán vui lớp 7A',           'MATH7A01',  'Public',  11, 4);

INSERT INTO CLASSROOM_ENROLLMENT (LearnerID, ClassroomID, JoinedDate) VALUES
( 2, 1, CURDATE() - INTERVAL 48 DAY), ( 3, 1, CURDATE() - INTERVAL 44 DAY), ( 4, 1, CURDATE() - INTERVAL 39 DAY),
( 5, 1, CURDATE() - INTERVAL 34 DAY), ( 6, 1, CURDATE() - INTERVAL 29 DAY), ( 7, 1, CURDATE() - INTERVAL 9 DAY),
( 1, 2, CURDATE() - INTERVAL 29 DAY), ( 8, 2, CURDATE() - INTERVAL 27 DAY), ( 9, 2, CURDATE() - INTERVAL 24 DAY),
(10, 2, CURDATE() - INTERVAL 19 DAY),
( 6, 3, CURDATE() - INTERVAL 14 DAY), ( 8, 3, CURDATE() - INTERVAL 19 DAY), ( 9, 3, CURDATE() - INTERVAL 17 DAY),
(11, 3, CURDATE() - INTERVAL 14 DAY), (13, 3, CURDATE() - INTERVAL 13 DAY),
( 3, 4, CURDATE() - INTERVAL 24 DAY), ( 4, 4, CURDATE() - INTERVAL 29 DAY), (13, 4, CURDATE() - INTERVAL 9 DAY),
( 1, 5, CURDATE() - INTERVAL 39 DAY), ( 2, 5, CURDATE() - INTERVAL 34 DAY), ( 5, 5, CURDATE() - INTERVAL 29 DAY),
(16, 5, CURDATE() - INTERVAL 14 DAY);

/* ------------------------------------------------------------------------
   LESSON_COMPLETION (fires the SC8 check and the 2.2.2 XP triggers)
   Past days: that day at 19:00.  Today: 00:0x (always today, never in the future).
   ------------------------------------------------------------------------ */

-- 1 minh.nguyen: finished course 1, started Japanese and Math. One lesson a day for 7 days -> streak 7
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(1, 14, CURDATE() - INTERVAL 12 DAY + INTERVAL 19 HOUR, 10, 100.00),
(1, 15, CURDATE() - INTERVAL 11 DAY + INTERVAL 19 HOUR, 15,  93.00),
(1,  1, CURDATE() - INTERVAL 6 DAY  + INTERVAL 19 HOUR, 12,  95.00),
(1,  2, CURDATE() - INTERVAL 5 DAY  + INTERVAL 19 HOUR, 10,  90.00),
(1,  3, CURDATE() - INTERVAL 4 DAY  + INTERVAL 19 HOUR, 15,  88.50),
(1,  4, CURDATE() - INTERVAL 3 DAY  + INTERVAL 19 HOUR, 20, 100.00),
(1,  5, CURDATE() - INTERVAL 2 DAY  + INTERVAL 19 HOUR, 20,  92.00),
(1,  6, CURDATE() - INTERVAL 1 DAY  + INTERVAL 19 HOUR, 25,  97.00),
(1,  7, CURDATE() + INTERVAL 6 MINUTE,                     15, 100.00);

-- 2 lan.nguyen: half of course 1 (3/6), Math and Music
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(2,  1, CURDATE() - INTERVAL 10 DAY + INTERVAL 19 HOUR, 10, 85.00),
(2,  2, CURDATE() - INTERVAL 9 DAY  + INTERVAL 19 HOUR, 10, 90.00),
(2,  3, CURDATE() - INTERVAL 8 DAY  + INTERVAL 19 HOUR, 15, 80.00),
(2, 14, CURDATE() - INTERVAL 7 DAY  + INTERVAL 19 HOUR, 10, 100.00),
(2, 16, CURDATE() - INTERVAL 2 DAY  + INTERVAL 19 HOUR, 10, 75.00),
(2, 17, CURDATE() + INTERVAL 2 MINUTE,                    15, 85.00);

-- 3 nam.nguyen: 4/6 of course 1, then Chess for 3 days in a row
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(3,  1, CURDATE() - INTERVAL 14 DAY + INTERVAL 19 HOUR, 10, 70.00),
(3,  2, CURDATE() - INTERVAL 13 DAY + INTERVAL 19 HOUR, 10, 80.00),
(3,  3, CURDATE() - INTERVAL 12 DAY + INTERVAL 19 HOUR, 15, 85.00),
(3,  4, CURDATE() - INTERVAL 11 DAY + INTERVAL 19 HOUR, 15, 90.00),
(3, 18, CURDATE() - INTERVAL 2 DAY  + INTERVAL 19 HOUR, 10, 100.00),
(3, 19, CURDATE() - INTERVAL 1 DAY  + INTERVAL 19 HOUR, 15, 86.50),
(3, 20, CURDATE() + INTERVAL 3 MINUTE,                     20, 92.00);

-- 4 bao.tran: finished lesson 1 but NOT lesson 2 (lesson 3 is blocked for him), 1 Chess lesson
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(4,  1, CURDATE() - INTERVAL 20 DAY + INTERVAL 19 HOUR, 10, 60.00),
(4, 18, CURDATE() - INTERVAL 9 DAY  + INTERVAL 19 HOUR, 10, 95.00);

-- 5 mai.tran: 2/6 of course 1 and Math
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(5,  1, CURDATE() - INTERVAL 15 DAY + INTERVAL 19 HOUR, 10, 100.00),
(5,  2, CURDATE() - INTERVAL 14 DAY + INTERVAL 19 HOUR, 10, 100.00),
(5, 14, CURDATE() - INTERVAL 3 DAY  + INTERVAL 19 HOUR, 10, 90.00),
(5, 15, CURDATE() - INTERVAL 2 DAY  + INTERVAL 19 HOUR, 15, 94.00);

-- 6 an.le: 5/6 of course 1, then Spanish yesterday and today
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(6,  1, CURDATE() - INTERVAL 25 DAY + INTERVAL 19 HOUR, 10, 90.00),
(6,  2, CURDATE() - INTERVAL 24 DAY + INTERVAL 19 HOUR, 10, 95.00),
(6,  3, CURDATE() - INTERVAL 23 DAY + INTERVAL 19 HOUR, 15, 92.00),
(6,  4, CURDATE() - INTERVAL 22 DAY + INTERVAL 19 HOUR, 15, 88.00),
(6,  5, CURDATE() - INTERVAL 21 DAY + INTERVAL 19 HOUR, 20, 91.00),
(6, 11, CURDATE() - INTERVAL 1 DAY  + INTERVAL 19 HOUR, 10, 100.00),
(6, 12, CURDATE() + INTERVAL 4 MINUTE,                    10, 95.00);

-- 7 huy.pham: enrolled in course 1 but has completed nothing (0 XP, 0%)

-- 8 linh.pham: the whole Japanese course (7 -> 8 -> 9 -> 10) and a Spanish lesson today
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(8,  7, CURDATE() - INTERVAL 10 DAY + INTERVAL 19 HOUR, 10, 100.00),
(8,  8, CURDATE() - INTERVAL 9 DAY  + INTERVAL 19 HOUR, 10, 90.00),
(8,  9, CURDATE() - INTERVAL 8 DAY  + INTERVAL 19 HOUR, 15, 88.00),
(8, 10, CURDATE() - INTERVAL 7 DAY  + INTERVAL 19 HOUR, 15, 97.00),
(8, 11, CURDATE() + INTERVAL 5 MINUTE,                    10, 92.00);

-- 9 tung.vo: Spanish only. He is enrolled in Japanese but has NOT completed lessons 7, 8, 9
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(9, 11, CURDATE() - INTERVAL 10 DAY + INTERVAL 19 HOUR, 10, 80.00),
(9, 12, CURDATE() - INTERVAL 9 DAY  + INTERVAL 19 HOUR, 10, 70.00),
(9, 13, CURDATE() - INTERVAL 8 DAY  + INTERVAL 19 HOUR, 15, 65.00);

-- 10 vy.dang: streak broken: studied today and yesterday, nothing 2 days ago, then Music 3 and 4 days ago
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(10, 16, CURDATE() - INTERVAL 4 DAY + INTERVAL 19 HOUR, 10, 80.00),
(10, 17, CURDATE() - INTERVAL 3 DAY + INTERVAL 19 HOUR, 15, 70.00),
(10,  8, CURDATE() - INTERVAL 1 DAY + INTERVAL 19 HOUR, 12, 90.00),
(10,  7, CURDATE() + INTERVAL 7 MINUTE,                    10, 100.00);

-- 11 dung.hoang (also an instructor): one Spanish lesson
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(11, 11, CURDATE() - INTERVAL 12 DAY + INTERVAL 19 HOUR, 10, 100.00);

-- 12 nhi.bui: not enrolled in any course (nothing to insert)

-- 13 vinh.do: Spanish, then Chess three days in a row up to today
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(13, 11, CURDATE() - INTERVAL 8 DAY + INTERVAL 19 HOUR, 10, 100.00),
(13, 12, CURDATE() - INTERVAL 7 DAY + INTERVAL 19 HOUR, 10, 100.00),
(13, 13, CURDATE() - INTERVAL 6 DAY + INTERVAL 19 HOUR, 15, 98.00),
(13, 18, CURDATE() - INTERVAL 2 DAY + INTERVAL 19 HOUR, 10, 100.00),
(13, 19, CURDATE() - INTERVAL 1 DAY + INTERVAL 19 HOUR, 12, 100.00),
(13, 20, CURDATE() + INTERVAL 8 MINUTE,                    25, 100.00);

-- 16 phuong.ly (also an instructor): one Math lesson
INSERT INTO LESSON_COMPLETION (LearnerID, LessonID, CompletedAt, EarnedXP, Accuracy) VALUES
(16, 14, CURDATE() - INTERVAL 5 DAY + INTERVAL 19 HOUR, 10, 85.00);

-- 18 test.account: not enrolled in any course (nothing to insert)

/* ------------------------------------------------------------------------
   ITEM_PURCHASE: GemsSpent = Quantity x GemCost, gems deducted by the trigger.
   The same learner buys the same item more than once at different times.
   ------------------------------------------------------------------------ */
INSERT INTO ITEM_PURCHASE (LearnerID, ItemID, PurchaseDate, Quantity, GemsSpent) VALUES
( 1, 1, NOW() - INTERVAL 20 DAY, 1, 200),
( 1, 1, NOW() - INTERVAL 5 DAY,  2, 400),
( 1, 3, NOW() - INTERVAL 2 DAY,  1, 100),
( 2, 2, NOW() - INTERVAL 10 DAY, 1, 350),
( 3, 5, NOW() - INTERVAL 7 DAY,  1, 500),
( 8, 4, NOW() - INTERVAL 3 DAY,  1, 1000),
(10, 1, NOW() - INTERVAL 2 DAY,  1, 200),
( 9, 3, NOW() - INTERVAL 1 DAY,  3, 300),
(13, 6, NOW() - INTERVAL 4 DAY,  1, 450);

/* ------------------------------------------------------------------------
   ASSIGNMENT (+ exercise types) and ASSIGNMENT_SUBMISSION (all four statuses)
   ------------------------------------------------------------------------ */
INSERT INTO ASSIGNMENT (ClassroomID, AssignmentNo, AssignmentTitle, TargetXP, StartDate, DueDate) VALUES
(1, 1, 'Greetings Quiz',            30, CURDATE() - INTERVAL 14 DAY, CURDATE() - INTERVAL 7 DAY),
(1, 2, 'Daily Life Vocabulary',     50, CURDATE() - INTERVAL 3 DAY,  CURDATE() + INTERVAL 11 DAY),
(2, 1, 'Hiragana Drill',            40, CURDATE() - INTERVAL 10 DAY, CURDATE() + INTERVAL 4 DAY),
(3, 1, 'Spanish Numbers Practice',  25, CURDATE() - INTERVAL 7 DAY,  CURDATE() + INTERVAL 7 DAY),
(4, 1, 'Opening Principles',        40, CURDATE() - INTERVAL 5 DAY,  CURDATE() + INTERVAL 9 DAY),
(5, 1, 'Counting Challenge',        30, CURDATE() - INTERVAL 9 DAY,  CURDATE() + INTERVAL 5 DAY);

INSERT INTO ASSIGNMENT_EXERCISE_TYPE (ClassroomID, AssignmentNo, ExerciseType) VALUES
(1, 1, 'Translation'), (1, 1, 'Listening'),
(1, 2, 'Matching'),    (1, 2, 'Fill in the Blank'), (1, 2, 'Reading'),
(2, 1, 'Reading'),     (2, 1, 'Matching'),
(3, 1, 'Listening'),   (3, 1, 'Speaking'),
(4, 1, 'Reading'),     (4, 1, 'Matching'),
(5, 1, 'Fill in the Blank'), (5, 1, 'Matching');

INSERT INTO ASSIGNMENT_SUBMISSION (LearnerID, ClassroomID, AssignmentNo, Status, TimeSpent, AccuracyScore) VALUES
( 2, 1, 1, 'Reviewed',    18, 92.50),
( 3, 1, 1, 'Submitted',   22, 85.00),
( 4, 1, 1, 'In Progress',  9, NULL),
( 5, 1, 1, 'Not Started',  0, NULL),
( 6, 1, 1, 'Reviewed',    15, 96.00),
( 2, 1, 2, 'In Progress',  6, NULL),
( 1, 2, 1, 'Submitted',   25, 88.00),
( 9, 2, 1, 'Not Started',  0, NULL),
( 6, 3, 1, 'Submitted',   12, 91.00),
(13, 4, 1, 'In Progress', 14, NULL),
( 1, 5, 1, 'Reviewed',    20, 94.00),
( 5, 5, 1, 'Submitted',   17, 80.00);

/* ------------------------------------------------------------------------
   Final steps: rank every league, then expire subscriptions whose EndDate has passed (SC12)
   ------------------------------------------------------------------------ */
CALL sp_RefreshLeagueRanks(NULL);

UPDATE SUBSCRIPTION SET Status = 'Expired' WHERE Status = 'Active' AND EndDate < CURDATE();

/* ------------------------------------------------------------------------
   Variables used by the demo block in 07_demo.sql (same session only)
   ------------------------------------------------------------------------ */
SET @course_id            = 2;    -- Japanese for Vietnamese Speakers
SET @learner_ok           = 9;    -- tung.vo: enrolled in course 2, completed none of lessons 7, 8, 9
SET @learner_unreg        = 12;   -- nhi.bui: not enrolled in any course
SET @learner_cascade      = 2;    -- lan.nguyen: follows, enrolment, lessons, league, purchases, submissions
SET @lesson_1             = 8;    -- no prerequisite
SET @lesson_2             = 9;    -- prerequisite: lesson 8
SET @lesson_other_prereq  = 7;    -- earlier lesson of the same course that tung.vo has not completed

/* ------------------------------------------------------------------------
   Row counts (every table must show at least 5)
   ------------------------------------------------------------------------ */
SELECT 'USERS' AS TableName, COUNT(*) AS Total FROM USERS
UNION ALL SELECT 'LEARNER', COUNT(*) FROM LEARNER
UNION ALL SELECT 'INSTRUCTOR', COUNT(*) FROM INSTRUCTOR
UNION ALL SELECT 'USER_FOLLOWS', COUNT(*) FROM USER_FOLLOWS
UNION ALL SELECT 'COURSE', COUNT(*) FROM COURSE
UNION ALL SELECT 'UNIT', COUNT(*) FROM UNIT
UNION ALL SELECT 'LESSON', COUNT(*) FROM LESSON
UNION ALL SELECT 'LEAGUE', COUNT(*) FROM LEAGUE
UNION ALL SELECT 'SHOP_ITEM', COUNT(*) FROM SHOP_ITEM
UNION ALL SELECT 'ITEM_PURCHASE', COUNT(*) FROM ITEM_PURCHASE
UNION ALL SELECT 'SUBSCRIPTION', COUNT(*) FROM SUBSCRIPTION
UNION ALL SELECT 'COURSE_ENROLLMENT', COUNT(*) FROM COURSE_ENROLLMENT
UNION ALL SELECT 'LESSON_COMPLETION', COUNT(*) FROM LESSON_COMPLETION
UNION ALL SELECT 'CLASSROOM', COUNT(*) FROM CLASSROOM
UNION ALL SELECT 'CLASSROOM_ENROLLMENT', COUNT(*) FROM CLASSROOM_ENROLLMENT
UNION ALL SELECT 'ASSIGNMENT', COUNT(*) FROM ASSIGNMENT
UNION ALL SELECT 'ASSIGNMENT_EXERCISE_TYPE', COUNT(*) FROM ASSIGNMENT_EXERCISE_TYPE
UNION ALL SELECT 'ASSIGNMENT_SUBMISSION', COUNT(*) FROM ASSIGNMENT_SUBMISSION;