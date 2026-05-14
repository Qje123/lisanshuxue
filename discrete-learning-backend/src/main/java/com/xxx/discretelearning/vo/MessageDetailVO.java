package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class MessageDetailVO {

    private Long id;
    private Long senderId;
    private String senderRealName;
    private String senderAvatarUrl;
    private String senderRole;
    private Long receiverId;
    private String receiverRealName;
    private String receiverAvatarUrl;
    private String receiverRole;
    private String title;
    private String content;
    private LocalDateTime sendTime;
    private Integer isRead;
}
