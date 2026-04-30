package com.xxx.discretelearning.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@TableName("paper")
public class Paper {

    @TableId(type = IdType.ASSIGN_ID)
    private Long id;

    @TableField("class_id")
    private Long classId;

    @TableField("teacher_id")
    private Long teacherId;

    private String title;

    @TableField("duration_minutes")
    private Integer durationMinutes;

    @TableField("total_score")
    private BigDecimal totalScore;

    private String status;

    @TableField("start_time")
    private LocalDateTime startTime;

    @TableField("end_time")
    private LocalDateTime endTime;

    @TableField("create_time")
    private LocalDateTime createTime;
}
