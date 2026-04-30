package com.xxx.discretelearning.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.util.List;

@Data
public class StudentExamSubmitRequest {

    @NotNull(message = "paperId不能为空")
    private Long paperId;

    @Valid
    @NotNull(message = "answers不能为空")
    @NotEmpty(message = "answers不能为空")
    private List<StudentExamAnswerRequest> answers;
}
