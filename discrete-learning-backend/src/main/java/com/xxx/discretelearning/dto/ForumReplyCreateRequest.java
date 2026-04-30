package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class ForumReplyCreateRequest {

    @NotBlank(message = "content不能为空")
    private String content;
}
