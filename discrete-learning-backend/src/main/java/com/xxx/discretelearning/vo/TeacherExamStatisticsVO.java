package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;

@Data
@AllArgsConstructor
public class TeacherExamStatisticsVO {

    private Long paperId;
    private String paperTitle;
    private Integer submitCount;
    private Integer gradedCount;
    private Integer pendingCount;
    private BigDecimal averageScore;
    private BigDecimal maxScore;
    private BigDecimal minScore;
}
