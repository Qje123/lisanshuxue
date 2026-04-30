package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class AdminClassUpdateRequest {

    @NotBlank(message = "className不能为空")
    @Size(max = 100, message = "className长度不能超过100")
    private String className;
    private Long teacherId;
}
