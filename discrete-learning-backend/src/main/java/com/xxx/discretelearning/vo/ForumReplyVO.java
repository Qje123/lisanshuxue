package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class ForumReplyVO {

    private Long replyId;
    private Long postId;
    private Long userId;
    private String userName;
    private String userAvatarUrl;
    private String content;
    private LocalDateTime createTime;
}
