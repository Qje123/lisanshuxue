package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class ForumPostCreateRequest {

    @NotBlank(message = "title不能为空")
    @Size(max = 100, message = "title长度不能超过100")
    private String title;

    @NotBlank(message = "content不能为空")
    private String content;
}
