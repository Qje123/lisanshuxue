USE `discrete_learning`;

-- 1) 测试账号（可重复执行）
-- 演示主账号使用 teacher01、student01、student02、student03；admin 仅保留为兼容账号
-- 密码统一为 123456（当前登录逻辑兼容明文与加密）
INSERT INTO `sys_user` (`id`, `username`, `password`, `real_name`, `role`, `phone`, `status`, `create_time`)
VALUES
  (2001, 'admin', '123456', 'admin', 'ADMIN', '13800000000', 1, NOW()),
  (2002, 'teacher01', '123456', 'teacher01', 'TEACHER', '13800020001', 1, NOW()),
  (2003, 'student01', '123456', 'student01', 'STUDENT', '13800010001', 1, NOW()),
  (2004, 'student02', '123456', 'student02', 'STUDENT', '13800010002', 1, NOW()),
  (2005, 'student03', '123456', 'student03', 'STUDENT', '13800010003', 1, NOW())
ON DUPLICATE KEY UPDATE
  `password` = VALUES(`password`),
  `real_name` = VALUES(`real_name`),
  `role` = VALUES(`role`),
  `phone` = VALUES(`phone`),
  `status` = VALUES(`status`);

-- 2) 固定班级：离散数学一班（授课教师 teacher01）
SET @teacher_id = (SELECT `id` FROM `sys_user` WHERE `username` = 'teacher01' LIMIT 1);
SET @student01_id = (SELECT `id` FROM `sys_user` WHERE `username` = 'student01' LIMIT 1);
SET @student02_id = (SELECT `id` FROM `sys_user` WHERE `username` = 'student02' LIMIT 1);
SET @student03_id = (SELECT `id` FROM `sys_user` WHERE `username` = 'student03' LIMIT 1);

INSERT INTO `class_info` (`id`, `class_name`, `teacher_id`, `create_time`)
SELECT 3001, 'discrete_class_1', @teacher_id, NOW()
WHERE @teacher_id IS NOT NULL
ON DUPLICATE KEY UPDATE
  `class_name` = VALUES(`class_name`),
  `teacher_id` = VALUES(`teacher_id`);

-- 清理同名冗余班级（保留 id=3001）
DELETE FROM `class_info` WHERE `class_name` = 'discrete_class_1' AND `id` <> 3001;

-- 3) 班级成员：student01、student02 加入离散数学一班
INSERT INTO `class_member` (`id`, `class_id`, `student_id`, `join_time`)
SELECT 4001, 3001, @student01_id, NOW()
WHERE @student01_id IS NOT NULL
ON DUPLICATE KEY UPDATE
  `class_id` = VALUES(`class_id`),
  `student_id` = VALUES(`student_id`);

INSERT INTO `class_member` (`id`, `class_id`, `student_id`, `join_time`)
SELECT 4002, 3001, @student02_id, NOW()
WHERE @student02_id IS NOT NULL
ON DUPLICATE KEY UPDATE
  `class_id` = VALUES(`class_id`),
  `student_id` = VALUES(`student_id`);

-- 清理该班级下非目标测试学生成员
DELETE FROM `class_member`
WHERE `class_id` = 3001
  AND `student_id` NOT IN (
    SELECT `id` FROM `sys_user` WHERE `username` IN ('student01', 'student02', 'student03')
  );

-- 4) 测试章节：默认由 teacher01 创建（可重复执行）
INSERT INTO `chapter` (`id`, `title`, `content`, `sort_no`, `teacher_id`, `create_time`, `update_time`)
SELECT
  5001,
  '第1章 集合与关系',
  '集合是离散数学中的基本概念，常用于描述具有共同特征的对象整体。本章主要介绍集合的表示方法、集合运算、笛卡尔积以及二元关系等内容。',
  1,
  @teacher_id,
  NOW(),
  NOW()
WHERE @teacher_id IS NOT NULL
ON DUPLICATE KEY UPDATE
  `title` = VALUES(`title`),
  `content` = VALUES(`content`),
  `sort_no` = VALUES(`sort_no`),
  `teacher_id` = VALUES(`teacher_id`),
  `update_time` = NOW();

INSERT INTO `chapter` (`id`, `title`, `content`, `sort_no`, `teacher_id`, `create_time`, `update_time`)
SELECT
  5002,
  '第2章 命题逻辑',
  '命题逻辑是离散数学的重要组成部分，主要研究命题、逻辑联结词、真值表以及命题公式之间的等价关系。',
  2,
  @teacher_id,
  NOW(),
  NOW()
WHERE @teacher_id IS NOT NULL
ON DUPLICATE KEY UPDATE
  `title` = VALUES(`title`),
  `content` = VALUES(`content`),
  `sort_no` = VALUES(`sort_no`),
  `teacher_id` = VALUES(`teacher_id`),
  `update_time` = NOW();

INSERT INTO `chapter` (`id`, `title`, `content`, `sort_no`, `teacher_id`, `create_time`, `update_time`)
SELECT
  5003,
  '第3章 图论基础',
  '图论主要研究顶点与边之间的关系，在计算机网络、路径规划和数据结构等领域具有广泛应用。',
  3,
  @teacher_id,
  NOW(),
  NOW()
WHERE @teacher_id IS NOT NULL
ON DUPLICATE KEY UPDATE
  `title` = VALUES(`title`),
  `content` = VALUES(`content`),
  `sort_no` = VALUES(`sort_no`),
  `teacher_id` = VALUES(`teacher_id`),
  `update_time` = NOW();

-- 清理 teacher01 名下同标题冗余章节（保留固定测试 id）
DELETE FROM `chapter`
WHERE `teacher_id` = @teacher_id
  AND (
    (`title` = '第1章 集合与关系' AND `id` <> 5001) OR
    (`title` = '第2章 命题逻辑' AND `id` <> 5002) OR
    (`title` = '第3章 图论基础' AND `id` <> 5003)
  );
