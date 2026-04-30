package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;

@Data
public class TeacherQuestionUpdateRequest {

    @NotNull(message = "chapterId不能为空")
    private Long chapterId;

    @NotBlank(message = "questionType不能为空")
    private String questionType;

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

    @NotNull(message = "score不能为空")
    @DecimalMin(value = "0.01", message = "score必须大于0")
    private BigDecimal score;
}
