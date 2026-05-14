package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class MessageListVO {

    private Long id;
    private Long senderId;
    private String senderRealName;
    private String senderAvatarUrl;
    private Long receiverId;
    private String receiverRealName;
    private String receiverAvatarUrl;
    private String title;
    private String contentSummary;
    private LocalDateTime sendTime;
    private Integer isRead;
}
