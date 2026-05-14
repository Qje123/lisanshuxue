package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class MessageContactVO {

    private Long userId;
    private String username;
    private String realName;
    private String role;
    private String avatarUrl;
}
