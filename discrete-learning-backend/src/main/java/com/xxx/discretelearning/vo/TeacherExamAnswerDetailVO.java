package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;

@Data
@AllArgsConstructor
public class TeacherExamAnswerDetailVO {

    private Long questionId;
    private String questionType;
    private String stem;
    private String optionA;
    private String optionB;
    private String optionC;
    private String optionD;
    private String studentAnswer;
    private String correctAnswer;
    private Integer isCorrect;
    private BigDecimal score;
    private BigDecimal questionScore;
    private String analysis;
}
