package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;

@Data
public class StudentExamAnswerRequest {

    @NotNull(message = "questionId不能为空")
    private Long questionId;

    private String studentAnswer;
}
