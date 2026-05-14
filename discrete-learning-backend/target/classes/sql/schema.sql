-- 基于最终修正版文档的建库建表脚本
CREATE DATABASE IF NOT EXISTS `discrete_learning`;
ALTER DATABASE `discrete_learning` CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;

USE `discrete_learning`;

-- 1) 用户表
CREATE TABLE IF NOT EXISTS `sys_user` (
  `id` BIGINT NOT NULL,
  `username` VARCHAR(50) NOT NULL,
  `password` VARCHAR(100) NOT NULL,
  `real_name` VARCHAR(50) NOT NULL,
  `nickname` VARCHAR(50) DEFAULT NULL COMMENT '昵称',
  `role` ENUM('STUDENT', 'TEACHER') NOT NULL,
  `phone` VARCHAR(20) DEFAULT NULL,
  `email` VARCHAR(100) DEFAULT NULL,
  `avatar_url` VARCHAR(500) DEFAULT NULL,
  `class_id` BIGINT DEFAULT NULL,
  `class_join_time` DATETIME DEFAULT NULL,
  `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_sys_user_username` (`username`),
  KEY `idx_sys_user_class_id` (`class_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 2) 班级表
CREATE TABLE IF NOT EXISTS `class_info` (
  `id` BIGINT NOT NULL,
  `class_name` VARCHAR(100) NOT NULL,
  `teacher_id` BIGINT NOT NULL,
  `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_class_info_teacher_id` (`teacher_id`),
  CONSTRAINT `fk_class_info_teacher`
    FOREIGN KEY (`teacher_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 3) 章节表
CREATE TABLE IF NOT EXISTS `chapter` (
  `id` BIGINT NOT NULL,
  `title` VARCHAR(100) NOT NULL,
  `content` TEXT NOT NULL,
  `sort_no` INT NOT NULL DEFAULT 0,
  `teacher_id` BIGINT NOT NULL,
  `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `update_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_chapter_teacher_id` (`teacher_id`),
  CONSTRAINT `fk_chapter_teacher`
    FOREIGN KEY (`teacher_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 4) 章节资源表：一个章节可挂多个视频/文档资源
CREATE TABLE IF NOT EXISTS `chapter_resource` (
  `id` BIGINT NOT NULL,
  `chapter_id` BIGINT NOT NULL,
  `resource_type` VARCHAR(20) NOT NULL DEFAULT 'VIDEO',
  `title` VARCHAR(100) NOT NULL,
  `resource_url` VARCHAR(500) NOT NULL,
  `resource_desc` VARCHAR(255) DEFAULT NULL,
  `sort_no` INT NOT NULL DEFAULT 0,
  `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `update_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_chapter_resource_chapter_id` (`chapter_id`),
  CONSTRAINT `fk_chapter_resource_chapter`
    FOREIGN KEY (`chapter_id`) REFERENCES `chapter` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 5) 作业表
-- 5) Student video progress
CREATE TABLE IF NOT EXISTS `student_video_progress` (
  `id` BIGINT NOT NULL,
  `student_id` BIGINT NOT NULL,
  `chapter_id` BIGINT NOT NULL,
  `resource_id` BIGINT NOT NULL,
  `current_seconds` INT NOT NULL DEFAULT 0,
  `duration_seconds` INT NOT NULL DEFAULT 0,
  `progress_percent` INT NOT NULL DEFAULT 0,
  `status` ENUM('NOT_STARTED', 'WATCHING', 'FINISHED') NOT NULL DEFAULT 'NOT_STARTED',
  `last_watch_time` DATETIME DEFAULT NULL,
  `finish_time` DATETIME DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_student_video_progress` (`student_id`, `resource_id`),
  KEY `idx_student_video_progress_chapter_id` (`chapter_id`),
  KEY `idx_student_video_progress_resource_id` (`resource_id`),
  CONSTRAINT `fk_student_video_progress_student`
    FOREIGN KEY (`student_id`) REFERENCES `sys_user` (`id`),
  CONSTRAINT `fk_student_video_progress_chapter`
    FOREIGN KEY (`chapter_id`) REFERENCES `chapter` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_student_video_progress_resource`
    FOREIGN KEY (`resource_id`) REFERENCES `chapter_resource` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `assignment` (
  `id` BIGINT NOT NULL,
  `class_id` BIGINT NOT NULL,
  `chapter_id` BIGINT DEFAULT NULL,
  `teacher_id` BIGINT NOT NULL,
  `title` VARCHAR(100) NOT NULL,
  `content` TEXT NOT NULL,
  `start_time` DATETIME NOT NULL,
  `end_time` DATETIME NOT NULL,
  `status` ENUM('DRAFT', 'PUBLISHED', 'CANCELLED') NOT NULL DEFAULT 'DRAFT',
  `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_assignment_class_id` (`class_id`),
  KEY `idx_assignment_chapter_id` (`chapter_id`),
  KEY `idx_assignment_teacher_id` (`teacher_id`),
  CONSTRAINT `fk_assignment_class`
    FOREIGN KEY (`class_id`) REFERENCES `class_info` (`id`),
  CONSTRAINT `fk_assignment_chapter`
    FOREIGN KEY (`chapter_id`) REFERENCES `chapter` (`id`),
  CONSTRAINT `fk_assignment_teacher`
    FOREIGN KEY (`teacher_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 6) 作业提交表
CREATE TABLE IF NOT EXISTS `assignment_submit` (
  `id` BIGINT NOT NULL,
  `assignment_id` BIGINT NOT NULL,
  `student_id` BIGINT NOT NULL,
  `answer_content` TEXT NOT NULL,
  `image_urls` JSON DEFAULT NULL,
  `submit_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `score` DECIMAL(5,2) DEFAULT NULL,
  `comment` TEXT DEFAULT NULL,
  `graded_by` BIGINT DEFAULT NULL,
  `graded_time` DATETIME DEFAULT NULL,
  `status` ENUM('SUBMITTED', 'GRADED') NOT NULL DEFAULT 'SUBMITTED',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_assignment_submit_assignment_student` (`assignment_id`, `student_id`),
  KEY `idx_assignment_submit_student_id` (`student_id`),
  KEY `idx_assignment_submit_graded_by` (`graded_by`),
  CONSTRAINT `fk_assignment_submit_assignment`
    FOREIGN KEY (`assignment_id`) REFERENCES `assignment` (`id`),
  CONSTRAINT `fk_assignment_submit_student`
    FOREIGN KEY (`student_id`) REFERENCES `sys_user` (`id`),
  CONSTRAINT `fk_assignment_submit_graded_by`
    FOREIGN KEY (`graded_by`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 7) 题库表
CREATE TABLE IF NOT EXISTS `question` (
  `id` BIGINT NOT NULL,
  `chapter_id` BIGINT NOT NULL,
  `teacher_id` BIGINT NOT NULL,
  `question_type` ENUM('SINGLE', 'JUDGE', 'BLANK', 'SUBJECTIVE') NOT NULL,
  `difficulty` ENUM('EASY', 'MEDIUM', 'HARD') NOT NULL DEFAULT 'MEDIUM',
  `stem` TEXT NOT NULL,
  `option_a` VARCHAR(255) DEFAULT NULL,
  `option_b` VARCHAR(255) DEFAULT NULL,
  `option_c` VARCHAR(255) DEFAULT NULL,
  `option_d` VARCHAR(255) DEFAULT NULL,
  `correct_answer` TEXT NOT NULL,
  `analysis` TEXT DEFAULT NULL,
  `score` DECIMAL(5,2) NOT NULL,
  `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `update_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_question_chapter_id` (`chapter_id`),
  KEY `idx_question_teacher_id` (`teacher_id`),
  CONSTRAINT `fk_question_chapter`
    FOREIGN KEY (`chapter_id`) REFERENCES `chapter` (`id`),
  CONSTRAINT `fk_question_teacher`
    FOREIGN KEY (`teacher_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 8) 试卷表
CREATE TABLE IF NOT EXISTS `paper` (
  `id` BIGINT NOT NULL,
  `class_id` BIGINT NOT NULL,
  `teacher_id` BIGINT NOT NULL,
  `title` VARCHAR(100) NOT NULL,
  `duration_minutes` INT NOT NULL,
  `total_score` DECIMAL(6,2) NOT NULL DEFAULT 0.00,
  `status` ENUM('DRAFT', 'PUBLISHED', 'CANCELLED') NOT NULL DEFAULT 'DRAFT',
  `start_time` DATETIME NOT NULL,
  `end_time` DATETIME NOT NULL,
  `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_paper_class_id` (`class_id`),
  KEY `idx_paper_teacher_id` (`teacher_id`),
  CONSTRAINT `fk_paper_class`
    FOREIGN KEY (`class_id`) REFERENCES `class_info` (`id`),
  CONSTRAINT `fk_paper_teacher`
    FOREIGN KEY (`teacher_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 9) 试卷题目关联表
CREATE TABLE IF NOT EXISTS `paper_question` (
  `id` BIGINT NOT NULL,
  `paper_id` BIGINT NOT NULL,
  `question_id` BIGINT NOT NULL,
  `sort_no` INT NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_paper_question_paper_question` (`paper_id`, `question_id`),
  KEY `idx_paper_question_question_id` (`question_id`),
  CONSTRAINT `fk_paper_question_paper`
    FOREIGN KEY (`paper_id`) REFERENCES `paper` (`id`),
  CONSTRAINT `fk_paper_question_question`
    FOREIGN KEY (`question_id`) REFERENCES `question` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 10) 考试记录表
CREATE TABLE IF NOT EXISTS `exam_record` (
  `id` BIGINT NOT NULL,
  `paper_id` BIGINT NOT NULL,
  `student_id` BIGINT NOT NULL,
  `total_score` DECIMAL(6,2) NOT NULL DEFAULT 0.00,
  `start_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `deadline_time` DATETIME NOT NULL,
  `submit_time` DATETIME NULL DEFAULT NULL,
  `status` ENUM('IN_PROGRESS', 'SUBMITTED', 'GRADED') NOT NULL DEFAULT 'IN_PROGRESS',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_exam_record_paper_student` (`paper_id`, `student_id`),
  KEY `idx_exam_record_student_id` (`student_id`),
  CONSTRAINT `fk_exam_record_paper`
    FOREIGN KEY (`paper_id`) REFERENCES `paper` (`id`),
  CONSTRAINT `fk_exam_record_student`
    FOREIGN KEY (`student_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 11) 学生答题表
CREATE TABLE IF NOT EXISTS `exam_answer` (
  `id` BIGINT NOT NULL,
  `record_id` BIGINT NOT NULL,
  `question_id` BIGINT NOT NULL,
  `student_answer` TEXT NOT NULL,
  `image_urls` TEXT DEFAULT NULL,
  `is_correct` TINYINT NOT NULL DEFAULT 0,
  `score` DECIMAL(5,2) NOT NULL DEFAULT 0.00,
  `comment` TEXT DEFAULT NULL,
  `graded_by` BIGINT DEFAULT NULL,
  `graded_time` DATETIME DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_exam_answer_record_id` (`record_id`),
  KEY `idx_exam_answer_question_id` (`question_id`),
  KEY `idx_exam_answer_graded_by` (`graded_by`),
  CONSTRAINT `fk_exam_answer_record`
    FOREIGN KEY (`record_id`) REFERENCES `exam_record` (`id`),
  CONSTRAINT `fk_exam_answer_question`
    FOREIGN KEY (`question_id`) REFERENCES `question` (`id`),
  CONSTRAINT `fk_exam_answer_graded_by`
    FOREIGN KEY (`graded_by`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 12) 私信表
CREATE TABLE IF NOT EXISTS `private_message` (
  `id` BIGINT NOT NULL,
  `sender_id` BIGINT NOT NULL,
  `receiver_id` BIGINT NOT NULL,
  `title` VARCHAR(100) NOT NULL,
  `content` TEXT NOT NULL,
  `send_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `is_read` TINYINT NOT NULL DEFAULT 0,
  `sender_deleted` TINYINT NOT NULL DEFAULT 0,
  `receiver_deleted` TINYINT NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `idx_private_message_sender_id` (`sender_id`),
  KEY `idx_private_message_receiver_id` (`receiver_id`),
  CONSTRAINT `fk_private_message_sender`
    FOREIGN KEY (`sender_id`) REFERENCES `sys_user` (`id`),
  CONSTRAINT `fk_private_message_receiver`
    FOREIGN KEY (`receiver_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 13) 论坛帖子表
CREATE TABLE IF NOT EXISTS `forum_post` (
  `id` BIGINT NOT NULL,
  `parent_id` BIGINT DEFAULT NULL,
  `user_id` BIGINT NOT NULL,
  `title` VARCHAR(100) DEFAULT NULL,
  `post_type` ENUM('STUDY', 'HELP', 'EXAM', 'EXPERIENCE') NOT NULL DEFAULT 'STUDY',
  `content` TEXT NOT NULL,
  `create_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `update_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `is_deleted` TINYINT NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  KEY `idx_forum_post_parent_id` (`parent_id`),
  KEY `idx_forum_post_user_id` (`user_id`),
  CONSTRAINT `fk_forum_post_parent`
    FOREIGN KEY (`parent_id`) REFERENCES `forum_post` (`id`),
  CONSTRAINT `fk_forum_post_user`
    FOREIGN KEY (`user_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
