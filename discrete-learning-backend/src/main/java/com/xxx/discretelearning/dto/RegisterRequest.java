package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class RegisterRequest {

    @NotBlank(message = "username不能为空")
    @Size(min = 4, max = 50, message = "username长度应为4-50")
    private String username;

    @NotBlank(message = "password不能为空")
    @Size(min = 6, max = 32, message = "password长度应为6-32")
    private String password;

    @NotBlank(message = "realName不能为空")
    @Size(max = 50, message = "realName长度不能超过50")
    private String realName;

    @Pattern(regexp = "^$|^1\\d{10}$", message = "phone格式不正确")
    private String phone;

    @Pattern(regexp = "^$|^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$", message = "email格式不正确")
    private String email;

    private Long classId;

    @Pattern(regexp = "^$|STUDENT|TEACHER", message = "role只能为STUDENT或TEACHER")
    private String role;

    private String teacherInviteCode;
}
