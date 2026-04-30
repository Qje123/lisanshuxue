package com.xxx.discretelearning.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@TableName("private_message")
public class PrivateMessage {

    @TableId(type = IdType.ASSIGN_ID)
    private Long id;

    @TableField("sender_id")
    private Long senderId;

    @TableField("receiver_id")
    private Long receiverId;

    private String title;

    private String content;

    @TableField("send_time")
    private LocalDateTime sendTime;

    @TableField("is_read")
    private Integer isRead;

    @TableField("sender_deleted")
    private Integer senderDeleted;

    @TableField("receiver_deleted")
    private Integer receiverDeleted;
}
