package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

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
    private List<String> imageUrls;
    private String comment;
    private Long gradedBy;
    private LocalDateTime gradedTime;
}
