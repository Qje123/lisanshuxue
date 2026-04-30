USE `discrete_learning`;

-- 1) 试卷表：删除 paper_type，新增答题时长，并补齐状态枚举
ALTER TABLE `paper`
  DROP COLUMN `paper_type`,
  ADD COLUMN `duration_minutes` INT NOT NULL DEFAULT 60 AFTER `title`,
  MODIFY COLUMN `status` ENUM('DRAFT', 'PUBLISHED', 'CANCELLED') NOT NULL DEFAULT 'DRAFT';

-- 2) 考试记录表：支持开考时间、个人截止时间、进行中状态
ALTER TABLE `exam_record`
  ADD COLUMN `start_time` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP AFTER `total_score`,
  ADD COLUMN `deadline_time` DATETIME NULL AFTER `start_time`,
  MODIFY COLUMN `submit_time` DATETIME NULL DEFAULT NULL,
  MODIFY COLUMN `status` ENUM('IN_PROGRESS', 'SUBMITTED') NOT NULL DEFAULT 'IN_PROGRESS';

-- 3) 为已有已提交记录补全开考时间与截止时间
UPDATE `exam_record` er
JOIN `paper` p ON p.`id` = er.`paper_id`
SET er.`start_time` = COALESCE(er.`start_time`, er.`submit_time`, NOW()),
    er.`deadline_time` = COALESCE(er.`deadline_time`, p.`end_time`),
    er.`status` = CASE
      WHEN er.`submit_time` IS NULL THEN 'IN_PROGRESS'
      ELSE 'SUBMITTED'
    END;

-- 4) 将 deadline_time 改为必填
ALTER TABLE `exam_record`
  MODIFY COLUMN `deadline_time` DATETIME NOT NULL;
