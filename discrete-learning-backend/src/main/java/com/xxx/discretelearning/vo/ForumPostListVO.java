package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class ForumPostListVO {

    private Long postId;
    private String title;
    private String postType;
    private String contentSummary;
    private String userName;
    private String userAvatarUrl;
    private LocalDateTime createTime;
    private Integer replyCount;
}
