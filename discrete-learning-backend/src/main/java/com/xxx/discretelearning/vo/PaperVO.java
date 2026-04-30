package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class PaperVO {

    private Long id;
    private Long classId;
    private String className;
    private Long teacherId;
    private String title;
    private Integer durationMinutes;
    private BigDecimal totalScore;
    private String status;
    private LocalDateTime startTime;
    private LocalDateTime endTime;
    private LocalDateTime createTime;
    private Integer questionCount;
    private Boolean hasExamRecord;
}
