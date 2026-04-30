package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class AdminUserUpdateRequest {

    @Size(max = 50, message = "realName长度不能超过50")
    private String realName;

    @Pattern(regexp = "^$|^1\\d{10}$", message = "phone格式不正确")
    private String phone;

    @Pattern(regexp = "STUDENT|TEACHER|ADMIN", message = "role必须为STUDENT/TEACHER/ADMIN")
    private String role;

    @Min(value = 0, message = "status只能为0或1")
    @Max(value = 1, message = "status只能为0或1")
    private Integer status;
}
