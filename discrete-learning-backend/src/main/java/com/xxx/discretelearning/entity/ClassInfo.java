package com.xxx.discretelearning.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("class_info")
public class ClassInfo {

    @TableId(type = IdType.ASSIGN_ID)
    private Long id;

    @TableField("class_name")
    private String className;

    @TableField("teacher_id")
    private Long teacherId;

    @TableField("create_time")
    private LocalDateTime createTime;
}
