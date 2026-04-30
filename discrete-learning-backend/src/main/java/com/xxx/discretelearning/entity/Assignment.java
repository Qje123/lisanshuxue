package com.xxx.discretelearning.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("assignment")
public class Assignment {

    @TableId(type = IdType.ASSIGN_ID)
    private Long id;

    @TableField("class_id")
    private Long classId;

    @TableField("chapter_id")
    private Long chapterId;

    @TableField("teacher_id")
    private Long teacherId;

    private String title;

    private String content;

    @TableField("start_time")
    private LocalDateTime startTime;

    @TableField("end_time")
    private LocalDateTime endTime;

    private String status;

    @TableField("create_time")
    private LocalDateTime createTime;
}
