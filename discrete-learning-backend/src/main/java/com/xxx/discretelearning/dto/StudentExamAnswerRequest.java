package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.util.List;

@Data
public class StudentExamAnswerRequest {

    @NotNull(message = "questionId不能为空")
    private Long questionId;

    private String studentAnswer;

    private List<String> imageUrls;
}
