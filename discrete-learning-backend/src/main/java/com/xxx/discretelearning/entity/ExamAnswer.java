package com.xxx.discretelearning.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@TableName("exam_answer")
public class ExamAnswer {

    @TableId(type = IdType.ASSIGN_ID)
    private Long id;

    @TableField("record_id")
    private Long recordId;

    @TableField("question_id")
    private Long questionId;

    @TableField("student_answer")
    private String studentAnswer;

    @TableField("image_urls")
    private String imageUrls;

    @TableField("is_correct")
    private Integer isCorrect;

    private BigDecimal score;

    private String comment;

    @TableField("graded_by")
    private Long gradedBy;

    @TableField("graded_time")
    private LocalDateTime gradedTime;
}
