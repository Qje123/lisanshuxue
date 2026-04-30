ALTER TABLE `assignment_submit`
  ADD COLUMN `image_urls` JSON NULL COMMENT '作业提交图片URL列表' AFTER `answer_content`;
