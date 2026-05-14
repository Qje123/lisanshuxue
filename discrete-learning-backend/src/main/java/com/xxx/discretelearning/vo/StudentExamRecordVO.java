package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class StudentExamRecordVO {

    private Long recordId;
    private Long paperId;
    private String paperTitle;
    private Integer durationMinutes;
    private BigDecimal totalScore;
    private BigDecimal paperTotalScore;
    private LocalDateTime submitTime;
    private String status;
}
