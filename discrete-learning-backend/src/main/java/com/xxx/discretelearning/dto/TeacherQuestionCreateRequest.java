package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;

@Data
public class TeacherQuestionCreateRequest {

    @NotNull(message = "chapterId不能为空")
    private Long chapterId;

    @NotBlank(message = "questionType不能为空")
    private String questionType;

    @NotBlank(message = "difficulty不能为空")
    private String difficulty;

    @NotBlank(message = "stem不能为空")
    private String stem;

    private String optionA;

    private String optionB;

    private String optionC;

    private String optionD;

    @NotBlank(message = "correctAnswer不能为空")
    private String correctAnswer;

    @NotBlank(message = "analysis不能为空")
    private String analysis;

    private BigDecimal score;
}
