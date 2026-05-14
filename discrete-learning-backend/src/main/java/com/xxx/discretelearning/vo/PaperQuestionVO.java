package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;

@Data
@AllArgsConstructor
public class PaperQuestionVO {

    private Long paperQuestionId;
    private Integer sortNo;
    private Long questionId;
    private Long chapterId;
    private String questionType;
    private String difficulty;
    private String stem;
    private String optionA;
    private String optionB;
    private String optionC;
    private String optionD;
    private String correctAnswer;
    private String analysis;
    private BigDecimal score;
}
