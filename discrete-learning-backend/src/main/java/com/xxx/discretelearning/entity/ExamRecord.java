package com.xxx.discretelearning.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@TableName("exam_record")
public class ExamRecord {

    @TableId(type = IdType.ASSIGN_ID)
    private Long id;

    @TableField("paper_id")
    private Long paperId;

    @TableField("student_id")
    private Long studentId;

    @TableField("total_score")
    private BigDecimal totalScore;

    @TableField("start_time")
    private LocalDateTime startTime;

    @TableField("deadline_time")
    private LocalDateTime deadlineTime;

    @TableField("submit_time")
    private LocalDateTime submitTime;

    private String status;
}
