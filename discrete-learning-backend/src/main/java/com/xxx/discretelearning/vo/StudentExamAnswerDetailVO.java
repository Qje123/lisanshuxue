package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;

@Data
@AllArgsConstructor
public class StudentExamAnswerDetailVO {

    private Long questionId;
    private String questionType;
    private String stem;
    private String studentAnswer;
    private String correctAnswer;
    private Integer isCorrect;
    private BigDecimal score;
    private BigDecimal questionScore;
    private String analysis;
}
