package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class RegisterVO {

    private Long userId;
    private String username;
    private String realName;
    private String role;
}
