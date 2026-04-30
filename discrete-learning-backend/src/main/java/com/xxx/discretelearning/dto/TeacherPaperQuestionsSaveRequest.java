package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.util.List;

@Data
public class TeacherPaperQuestionsSaveRequest {

    @NotNull(message = "questionIds不能为空")
    private List<Long> questionIds;
}
