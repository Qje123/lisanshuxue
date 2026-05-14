package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class StudentExamSubmitVO {

    private Long recordId;
    private Long paperId;
    private BigDecimal totalScore;
    private LocalDateTime submitTime;
    private String status;
}
