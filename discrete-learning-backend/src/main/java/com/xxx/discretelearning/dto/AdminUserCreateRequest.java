package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class AdminUserCreateRequest {

    @NotBlank(message = "username不能为空")
    @Size(min = 4, max = 50, message = "username长度应为4-50")
    private String username;

    @NotBlank(message = "password不能为空")
    @Size(min = 6, max = 32, message = "password长度应为6-32")
    private String password;

    @NotBlank(message = "realName不能为空")
    @Size(max = 50, message = "realName长度不能超过50")
    private String realName;

    @NotBlank(message = "role不能为空")
    @Pattern(regexp = "STUDENT|TEACHER|ADMIN", message = "role必须为STUDENT/TEACHER/ADMIN")
    private String role;

    @Pattern(regexp = "^$|^1\\d{10}$", message = "phone格式不正确")
    private String phone;

    private Integer status;
}
