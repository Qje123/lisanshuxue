package com.xxx.discretelearning.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@TableName("assignment_submit")
public class AssignmentSubmit {

    @TableId(type = IdType.ASSIGN_ID)
    private Long id;

    @TableField("assignment_id")
    private Long assignmentId;

    @TableField("student_id")
    private Long studentId;

    @TableField("answer_content")
    private String answerContent;

    @TableField("image_urls")
    private String imageUrls;

    @TableField("submit_time")
    private LocalDateTime submitTime;

    private BigDecimal score;

    private String comment;

    @TableField("graded_by")
    private Long gradedBy;

    @TableField("graded_time")
    private LocalDateTime gradedTime;

    private String status;
}
