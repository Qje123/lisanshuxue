package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class UpdateProfileRequest {

    @NotBlank(message = "realName不能为空")
    @Size(max = 50, message = "realName长度不能超过50")
    private String realName;

    @Size(max = 50, message = "nickname长度不能超过50")
    private String nickname;

    @Pattern(regexp = "^$|^1\\d{10}$", message = "phone格式不正确")
    private String phone;

    @Pattern(regexp = "^$|^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$", message = "email格式不正确")
    private String email;
}
