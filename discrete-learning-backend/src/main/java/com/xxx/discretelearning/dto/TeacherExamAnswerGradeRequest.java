package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;

@Data
public class TeacherExamAnswerGradeRequest {

    @NotNull(message = "questionId不能为空")
    private Long questionId;

    @NotNull(message = "score不能为空")
    @DecimalMin(value = "0.00", message = "score不能小于0")
    private BigDecimal score;
}
