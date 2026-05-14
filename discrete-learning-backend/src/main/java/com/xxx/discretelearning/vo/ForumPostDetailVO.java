package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class ForumPostDetailVO {

    private Long postId;
    private String title;
    private String postType;
    private String content;
    private Long userId;
    private String userName;
    private String userAvatarUrl;
    private LocalDateTime createTime;
    private LocalDateTime updateTime;
    private Integer replyCount;
}
