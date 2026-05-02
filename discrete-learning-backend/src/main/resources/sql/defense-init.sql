CREATE DATABASE IF NOT EXISTS `discrete_learning`;
USE `discrete_learning`;

-- 答辩初始化脚本
-- 作用：
-- 1. 清空当前业务数据
-- 2. 统一 sys_user.role 为双角色：STUDENT / TEACHER，并删除 sys_user.status
-- 3. 导入适合答辩展示的基础数据
--
-- 演示账号：
-- 教师端：
--   teacher01 / 123456
--   teacher02 / 123456
-- 学生端：
--   2200580120 / 123456
--   2200580121 / 123456
--   2200580122 / 123456
--   2200580123 / 123456
--   2200580124 / 123456
--   2200580125 / 123456
-- 预留现场注册：
--   2200580126 / 123456

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- 兼容旧库：论坛帖子表可能还没有 post_type 字段
SET @forum_post_table_exists := (
  SELECT COUNT(*)
  FROM information_schema.TABLES
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'forum_post'
);

SET @forum_post_type_exists := (
  SELECT COUNT(*)
  FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'forum_post'
    AND COLUMN_NAME = 'post_type'
);

SET @forum_post_add_type_sql := IF(
  @forum_post_table_exists = 1 AND @forum_post_type_exists = 0,
  "ALTER TABLE `forum_post` ADD COLUMN `post_type` ENUM('STUDY', 'HELP', 'EXAM', 'EXPERIENCE') NOT NULL DEFAULT 'STUDY' AFTER `title`",
  "SELECT 1"
);
PREPARE stmt_forum_post_add_type FROM @forum_post_add_type_sql;
EXECUTE stmt_forum_post_add_type;
DEALLOCATE PREPARE stmt_forum_post_add_type;

SET @forum_post_modify_type_sql := IF(
  @forum_post_table_exists = 1,
  "ALTER TABLE `forum_post` MODIFY COLUMN `post_type` ENUM('STUDY', 'HELP', 'EXAM', 'EXPERIENCE') NOT NULL DEFAULT 'STUDY'",
  "SELECT 1"
);
PREPARE stmt_forum_post_modify_type FROM @forum_post_modify_type_sql;
EXECUTE stmt_forum_post_modify_type;
DEALLOCATE PREPARE stmt_forum_post_modify_type;

SET @sys_user_email_exists := (
  SELECT COUNT(*)
  FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'sys_user'
    AND COLUMN_NAME = 'email'
);

SET @sys_user_add_email_sql := IF(
  @sys_user_email_exists = 0,
  "ALTER TABLE `sys_user` ADD COLUMN `email` VARCHAR(100) DEFAULT NULL AFTER `phone`",
  "SELECT 1"
);
PREPARE stmt_sys_user_add_email FROM @sys_user_add_email_sql;
EXECUTE stmt_sys_user_add_email;
DEALLOCATE PREPARE stmt_sys_user_add_email;

SET @sys_user_status_exists := (
  SELECT COUNT(*)
  FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'sys_user'
    AND COLUMN_NAME = 'status'
);

SET @sys_user_drop_status_sql := IF(
  @sys_user_status_exists = 1,
  "ALTER TABLE `sys_user` DROP COLUMN `status`",
  "SELECT 1"
);
PREPARE stmt_sys_user_drop_status FROM @sys_user_drop_status_sql;
EXECUTE stmt_sys_user_drop_status;
DEALLOCATE PREPARE stmt_sys_user_drop_status;

-- 先清空历史数据
DELETE FROM `exam_answer`;
DELETE FROM `exam_record`;
DELETE FROM `paper_question`;
DELETE FROM `paper`;
DELETE FROM `assignment_submit`;
DELETE FROM `assignment`;
DELETE FROM `question`;
DELETE FROM `forum_reply`;
DELETE FROM `forum_post`;
DELETE FROM `private_message`;
DELETE FROM `class_member`;
DELETE FROM `chapter`;
DELETE FROM `class_info`;
DELETE FROM `sys_user`;

-- 收紧角色枚举，确保与当前系统双角色架构一致
ALTER TABLE `sys_user`
MODIFY COLUMN `role` ENUM('STUDENT', 'TEACHER') NOT NULL;

SET FOREIGN_KEY_CHECKS = 1;

-- 1) 用户数据
INSERT INTO `sys_user` (`id`, `username`, `password`, `real_name`, `role`, `phone`, `email`, `create_time`) VALUES
  (10001, 'teacher01', '123456', '王老师', 'TEACHER', '13800020001', 'teacher01@demo.com', '2026-04-01 08:00:00'),
  (10002, 'teacher02', '123456', '刘老师', 'TEACHER', '13800020002', 'teacher02@demo.com', '2026-04-01 08:05:00'),
  (2200580120, '2200580120', '123456', '张晨', 'STUDENT', '13800010120', '2200580120@demo.com', '2026-04-01 09:00:00'),
  (2200580121, '2200580121', '123456', '李航', 'STUDENT', '13800010121', '2200580121@demo.com', '2026-04-01 09:02:00'),
  (2200580122, '2200580122', '123456', '周宁', 'STUDENT', '13800010122', '2200580122@demo.com', '2026-04-01 09:04:00'),
  (2200580123, '2200580123', '123456', '陈果', 'STUDENT', '13800010123', '2200580123@demo.com', '2026-04-01 09:06:00'),
  (2200580124, '2200580124', '123456', '吴桐', 'STUDENT', '13800010124', '2200580124@demo.com', '2026-04-01 09:08:00'),
  (2200580125, '2200580125', '123456', '赵越', 'STUDENT', '13800010125', '2200580125@demo.com', '2026-04-01 09:10:00');

-- 2) 班级数据：两个老师各带一个班，每班 3 名学生
INSERT INTO `class_info` (`id`, `class_name`, `teacher_id`, `create_time`) VALUES
  (30001, '离散数学一班', 10001, '2026-04-02 10:00:00'),
  (30002, '离散数学二班', 10002, '2026-04-02 10:05:00');

INSERT INTO `class_member` (`id`, `class_id`, `student_id`, `join_time`) VALUES
  (40001, 30001, 2200580120, '2026-04-02 10:10:00'),
  (40002, 30001, 2200580121, '2026-04-02 10:11:00'),
  (40003, 30001, 2200580122, '2026-04-02 10:12:00'),
  (40004, 30002, 2200580123, '2026-04-02 10:13:00'),
  (40005, 30002, 2200580124, '2026-04-02 10:14:00'),
  (40006, 30002, 2200580125, '2026-04-02 10:15:00');

-- 3) 章节数据：每位老师准备 2 个章节
INSERT INTO `chapter` (
  `id`, `title`, `content`, `sort_no`, `teacher_id`, `video_title`, `video_url`, `video_desc`, `create_time`, `update_time`
) VALUES
  (
    50001,
    '第1章 集合与关系',
    '本章介绍集合的表示方法、集合运算、笛卡尔积以及二元关系等核心概念，用于支撑学生完成离散数学入门学习。',
    1,
    10001,
    '集合与关系导学视频',
    'http://192.168.124.2:8080/videos/chapter1_sets_relations_intro.mp4',
    '本地静态视频，用于演示集合与关系章节学习',
    '2026-04-03 09:00:00',
    '2026-04-03 09:00:00'
  ),
  (
    50002,
    '第2章 命题逻辑',
    '本章介绍命题、联结词、真值表、等值演算和推理方法，为后续逻辑证明与题目训练打基础。',
    2,
    10001,
    '命题逻辑基础视频',
    'http://192.168.124.2:8080/videos/chapter2_propositional_logic_intro.mp4',
    '本地静态视频，用于演示命题逻辑章节学习',
    '2026-04-03 09:10:00',
    '2026-04-03 09:10:00'
  ),
  (
    50003,
    '第1章 集合与关系',
    '本章介绍集合的表示方法、集合运算、笛卡尔积以及二元关系等核心概念，用于支撑学生完成离散数学入门学习。',
    1,
    10002,
    '集合与关系导学视频',
    'http://192.168.124.2:8080/videos/chapter1_sets_relations_intro.mp4',
    '本地静态视频，用于演示集合与关系章节学习',
    '2026-04-03 09:20:00',
    '2026-04-03 09:20:00'
  ),
  (
    50004,
    '第2章 命题逻辑',
    '本章介绍命题、联结词、真值表、等值演算和推理方法，为后续逻辑证明与题目训练打基础。',
    2,
    10002,
    '命题逻辑基础视频',
    'http://192.168.124.2:8080/videos/chapter2_propositional_logic_intro.mp4',
    '本地静态视频，用于演示命题逻辑章节学习',
    '2026-04-03 09:30:00',
    '2026-04-03 09:30:00'
  );

-- 4) 作业数据：包含已批改、待批改、进行中草稿等状态
INSERT INTO `assignment` (
  `id`, `class_id`, `chapter_id`, `teacher_id`, `title`, `content`, `start_time`, `end_time`, `status`, `create_time`
) VALUES
  (
    60001, 30001, 50001, 10001,
    '作业1：集合与关系基础练习',
    '请完成集合表示、集合运算与关系判断相关练习，并总结等价关系的三个判定条件。',
    '2026-04-20 08:00:00', '2026-12-31 23:59:59', 'PUBLISHED', '2026-04-20 07:50:00'
  ),
  (
    60002, 30001, 50002, 10001,
    '作业2：命题逻辑课后作业',
    '请完成真值表分析、命题等值变换和简单推理证明题。',
    '2026-04-10 08:00:00', '2026-04-25 23:59:59', 'PUBLISHED', '2026-04-10 07:50:00'
  ),
  (
    60003, 30002, 50003, 10002,
    '作业1：集合与关系基础练习',
    '请完成集合表示、集合运算与关系判断相关练习，并总结等价关系的三个判定条件。',
    '2026-04-22 08:00:00', '2026-12-31 23:59:59', 'PUBLISHED', '2026-04-22 07:50:00'
  ),
  (
    60004, 30002, 50004, 10002,
    '作业2：命题逻辑课后作业',
    '请完成真值表分析、命题等值变换和简单推理证明题。',
    '2026-05-05 08:00:00', '2026-06-01 23:59:59', 'DRAFT', '2026-04-25 10:00:00'
  );

INSERT INTO `assignment_submit` (
  `id`, `assignment_id`, `student_id`, `answer_content`, `image_urls`, `submit_time`, `score`, `comment`, `graded_by`, `graded_time`, `status`
) VALUES
  (
    70001, 60002, 2200580120,
    '我使用真值表验证了两个命题公式的等值关系，并完成了推理证明题，结论正确。',
    NULL,
    '2026-04-18 19:20:00',
    92.00,
    '逻辑清晰，真值表分析准确，证明过程可再简洁一些。',
    10001,
    '2026-04-19 08:40:00',
    'GRADED'
  ),
  (
    70002, 60002, 2200580121,
    '已完成命题公式等值变换与推理证明，部分步骤写得较简单。',
    NULL,
    '2026-04-18 20:10:00',
    86.00,
    '基础掌握较好，建议补充关键推理步骤。',
    10001,
    '2026-04-19 08:55:00',
    'GRADED'
  ),
  (
    70003, 60001, 2200580122,
    '我完成了集合交并补与关系性质判断，并整理了等价关系的定义。',
    NULL,
    '2026-04-28 21:15:00',
    NULL,
    NULL,
    NULL,
    NULL,
    'SUBMITTED'
  ),
  (
    70004, 60003, 2200580123,
    '已完成集合交并补与关系性质判断，并补充整理了等价关系的判定条件。',
    NULL,
    '2026-04-29 18:45:00',
    90.00,
    '集合运算掌握较好，关系性质总结较完整。',
    10002,
    '2026-04-30 09:10:00',
    'GRADED'
  );

-- 5) 题库数据：两位教师分别准备题目
INSERT INTO `question` (
  `id`, `chapter_id`, `teacher_id`, `question_type`, `stem`,
  `option_a`, `option_b`, `option_c`, `option_d`,
  `correct_answer`, `analysis`, `score`, `create_time`, `update_time`
) VALUES
  (
    80001, 50001, 10001, 'SINGLE',
    '设 A={1,2}, B={2,3}，则 A∪B 的结果是？',
    '{1,2}', '{2,3}', '{1,2,3}', '{1,3}',
    'C', '并集包含两个集合中所有不重复元素。', 5.00, '2026-04-05 10:00:00', '2026-04-05 10:00:00'
  ),
  (
    80002, 50001, 10001, 'JUDGE',
    '自反、对称、传递同时成立的关系一定是等价关系。',
    '正确', '错误', NULL, NULL,
    'A', '等价关系定义即同时满足自反、对称、传递。', 5.00, '2026-04-05 10:05:00', '2026-04-05 10:05:00'
  ),
  (
    80003, 50002, 10001, 'SINGLE',
    '命题 p→q 的逆命题是？',
    'q→p', '~p→~q', '~q→~p', 'p∧q',
    'A', '逆命题是交换前件和后件得到 q→p。', 5.00, '2026-04-05 10:10:00', '2026-04-05 10:10:00'
  ),
  (
    80004, 50002, 10001, 'JUDGE',
    '若两个命题公式真值表完全相同，则它们逻辑等值。',
    '正确', '错误', NULL, NULL,
    'A', '逻辑等值可用真值表逐行比较判断。', 5.00, '2026-04-05 10:15:00', '2026-04-05 10:15:00'
  ),
  (
    80005, 50002, 10001, 'SINGLE',
    '下列哪一个是合取命题？',
    'p∨q', 'p∧q', 'p→q', '¬p',
    'B', '合取使用逻辑联结词“且”，即 ∧。', 3.00, '2026-04-05 10:20:00', '2026-04-05 10:20:00'
  ),
  (
    80006, 50002, 10001, 'JUDGE',
    '若命题 p 为真，则 ¬p 一定为假。',
    '正确', '错误', NULL, NULL,
    'A', '否命题与原命题真值相反。', 2.00, '2026-04-05 10:25:00', '2026-04-05 10:25:00'
  ),
  (
    80007, 50003, 10002, 'SINGLE',
    '设 A={1,2}, B={2,3}，则 A∪B 的结果是？',
    '{1,2}', '{2,3}', '{1,2,3}', '{1,3}',
    'C', '并集包含两个集合中所有不重复元素。', 5.00, '2026-04-05 11:00:00', '2026-04-05 11:00:00'
  ),
  (
    80008, 50003, 10002, 'JUDGE',
    '自反、对称、传递同时成立的关系一定是等价关系。',
    '正确', '错误', NULL, NULL,
    'A', '等价关系定义即同时满足自反、对称、传递。', 5.00, '2026-04-05 11:05:00', '2026-04-05 11:05:00'
  ),
  (
    80009, 50004, 10002, 'SINGLE',
    '命题 p→q 的逆命题是？',
    'q→p', '~p→~q', '~q→~p', 'p∧q',
    'A', '逆命题是交换前件和后件得到 q→p。', 5.00, '2026-04-05 11:10:00', '2026-04-05 11:10:00'
  ),
  (
    80010, 50004, 10002, 'JUDGE',
    '若两个命题公式真值表完全相同，则它们逻辑等值。',
    '正确', '错误', NULL, NULL,
    'A', '逻辑等值可用真值表逐行比较判断。', 5.00, '2026-04-05 11:15:00', '2026-04-05 11:15:00'
  );

-- 6) 试卷数据：包含草稿、已发布和已结束可查看结果的数据
INSERT INTO `paper` (
  `id`, `class_id`, `teacher_id`, `title`, `duration_minutes`, `total_score`, `status`, `start_time`, `end_time`, `create_time`
) VALUES
  (
    90001, 30001, 10001, '集合与关系单元测试', 30, 20.00, 'PUBLISHED',
    '2026-04-20 09:00:00', '2026-12-31 23:59:59', '2026-04-20 08:30:00'
  ),
  (
    90002, 30001, 10001, '命题逻辑课堂测验（草稿）', 20, 5.00, 'DRAFT',
    '2026-05-10 09:00:00', '2026-05-10 10:00:00', '2026-04-25 15:00:00'
  ),
  (
    90003, 30002, 10002, '集合与关系在线测试', 25, 20.00, 'PUBLISHED',
    '2026-04-22 14:00:00', '2026-12-31 23:59:59', '2026-04-22 13:30:00'
  ),
  (
    90004, 30001, 10001, '集合与关系阶段测试（已结束）', 30, 20.00, 'PUBLISHED',
    '2026-04-15 09:00:00', '2026-04-25 11:00:00', '2026-04-14 16:00:00'
  );

INSERT INTO `paper_question` (`id`, `paper_id`, `question_id`, `sort_no`) VALUES
  (91001, 90001, 80001, 1),
  (91002, 90001, 80002, 2),
  (91003, 90001, 80003, 3),
  (91004, 90001, 80004, 4),
  (91005, 90002, 80005, 1),
  (91006, 90002, 80006, 2),
  (91007, 90003, 80007, 1),
  (91008, 90003, 80008, 2),
  (91009, 90003, 80009, 3),
  (91010, 90003, 80010, 4),
  (91011, 90004, 80001, 1),
  (91012, 90004, 80002, 2),
  (91013, 90004, 80003, 3),
  (91014, 90004, 80004, 4);

INSERT INTO `exam_record` (
  `id`, `paper_id`, `student_id`, `total_score`, `start_time`, `deadline_time`, `submit_time`, `status`
) VALUES
  (
    100001, 90004, 2200580120, 20.00,
    '2026-04-20 09:00:00', '2026-04-20 09:30:00', '2026-04-20 09:18:00', 'SUBMITTED'
  ),
  (
    100002, 90004, 2200580121, 15.00,
    '2026-04-20 09:05:00', '2026-04-20 09:35:00', '2026-04-20 09:28:00', 'SUBMITTED'
  ),
  (
    100003, 90003, 2200580123, 15.00,
    '2026-04-29 14:00:00', '2026-04-29 14:25:00', '2026-04-29 14:19:00', 'SUBMITTED'
  );

INSERT INTO `exam_answer` (`id`, `record_id`, `question_id`, `student_answer`, `is_correct`, `score`) VALUES
  (101001, 100001, 80001, 'C', 1, 5.00),
  (101002, 100001, 80002, 'A', 1, 5.00),
  (101003, 100001, 80003, 'A', 1, 5.00),
  (101004, 100001, 80004, 'A', 1, 5.00),
  (101005, 100002, 80001, 'C', 1, 5.00),
  (101006, 100002, 80002, 'B', 0, 0.00),
  (101007, 100002, 80003, 'A', 1, 5.00),
  (101008, 100002, 80004, 'A', 1, 5.00),
  (101009, 100003, 80007, 'B', 1, 5.00),
  (101010, 100003, 80008, 'A', 1, 5.00),
  (101011, 100003, 80009, 'A', 0, 0.00),
  (101012, 100003, 80010, 'B', 1, 5.00);

-- 7) 私信数据：保留未读消息，便于展示消息提醒与聊天
INSERT INTO `private_message` (
  `id`, `sender_id`, `receiver_id`, `title`, `content`, `send_time`, `is_read`, `sender_deleted`, `receiver_deleted`
) VALUES
  (
    110001, 2200580121, 10001, '作业问题',
    '老师您好，命题逻辑作业第二题的证明步骤我有些不太确定，方便课后讲一下吗？',
    '2026-04-29 19:20:00', 0, 0, 0
  ),
  (
    110002, 10001, 2200580121, '回复：作业问题',
    '可以，明天上课前我再带你梳理一下真值表和推理步骤。',
    '2026-04-29 19:35:00', 1, 0, 0
  ),
  (
    110003, 2200580124, 10002, '测试时间确认',
    '老师，集合与关系在线测试今晚还能继续作答吗？',
    '2026-04-29 20:10:00', 0, 0, 0
  ),
  (
    110004, 10002, 2200580124, '回复：测试时间确认',
    '可以，在截止时间前都可以进入测试页面继续作答。',
    '2026-04-29 20:18:00', 1, 0, 0
  );

-- 8) 论坛数据：便于展示交流模块
INSERT INTO `forum_post` (`id`, `user_id`, `title`, `post_type`, `content`, `create_time`, `update_time`, `is_deleted`) VALUES
  (
    120001, 2200580120, '集合闭包性质怎么理解？', 'HELP',
    '我在做题时对闭包性质的理解不太稳定，想请教一下如何快速判断一个运算是否满足闭包。',
    '2026-04-26 15:00:00', '2026-04-26 15:00:00', 0
  ),
  (
    120002, 2200580123, '命题等值变换怎么做得更快？', 'EXAM',
    '老师好，我在做命题逻辑题时总感觉等值变换步骤很多，想请教一下有没有更稳的解题思路。',
    '2026-04-27 16:10:00', '2026-04-27 16:10:00', 0
  );

INSERT INTO `forum_reply` (`id`, `post_id`, `user_id`, `content`, `create_time`, `is_deleted`) VALUES
  (
    130001, 120001, 10001,
    '可以先看运算结果是否仍然落在原集合中，这是闭包判断最核心的一步。',
    '2026-04-26 16:00:00', 0
  ),
  (
    130002, 120001, 2200580121,
    '我也是先用定义去代，再结合几个典型反例来记忆，效果还不错。',
    '2026-04-26 16:20:00', 0
  ),
  (
    130003, 120002, 10002,
    '可以先判断目标式属于哪一类等值规则，再分步替换，配合真值表核对会更稳一些。',
    '2026-04-27 16:40:00', 0
  );

-- 脚本结束说明
-- 1. 运行后会保留两个教师、六个学生、两个班级的基础环境
-- 2. 学号 2200580126 未写入，答辩时可直接展示注册流程
-- 3. 当前数据已覆盖章节、作业、题库、试卷、考试结果、私信、论坛等核心模块
