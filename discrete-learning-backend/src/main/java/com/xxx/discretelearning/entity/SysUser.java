package com.xxx.discretelearning.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("sys_user")
public class SysUser {

    @TableId(type = IdType.ASSIGN_ID)
    private Long id;

    private String username;

    private String password;

    @TableField("real_name")
    private String realName;

    private String nickname;

    private String role;

    private String phone;

    private String email;

    @TableField("avatar_url")
    private String avatarUrl;

    @TableField("class_id")
    private Long classId;

    @TableField("class_join_time")
    private LocalDateTime classJoinTime;

    @TableField("create_time")
    private LocalDateTime createTime;
}
