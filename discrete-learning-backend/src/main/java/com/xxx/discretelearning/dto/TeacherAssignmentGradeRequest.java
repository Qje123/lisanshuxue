package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.math.BigDecimal;

@Data
public class TeacherAssignmentGradeRequest {

    @NotNull(message = "score不能为空")
    @DecimalMin(value = "0.00", message = "score不能小于0")
    @DecimalMax(value = "100.00", message = "score不能大于100")
    private BigDecimal score;

    @NotBlank(message = "comment不能为空")
    private String comment;
}
