package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class LoginVO {

    private String token;
    private Long userId;
    private String username;
    private String realName;
    private String nickname;
    private String role;
    private String avatarUrl;
}
