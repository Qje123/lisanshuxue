package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class ClassMemberVO {

    private Long studentId;
    private String username;
    private String realName;
    private String role;
    private String phone;
    private Integer status;
    private LocalDateTime joinTime;
}
