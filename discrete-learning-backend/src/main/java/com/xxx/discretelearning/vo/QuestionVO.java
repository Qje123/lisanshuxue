package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class QuestionVO {

    private Long id;
    private Long chapterId;
    private Long teacherId;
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
    private LocalDateTime createTime;
    private LocalDateTime updateTime;
}
