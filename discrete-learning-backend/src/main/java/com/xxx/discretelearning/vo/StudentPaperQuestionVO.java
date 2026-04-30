package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;

@Data
@AllArgsConstructor
public class StudentPaperQuestionVO {

    private Long questionId;
    private String questionType;
    private String stem;
    private String optionA;
    private String optionB;
    private String optionC;
    private String optionD;
    private BigDecimal score;
}
