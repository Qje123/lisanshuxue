package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class StudentPaperVO {

    private Long id;
    private Long classId;
    private String className;
    private String title;
    private Integer durationMinutes;
    private BigDecimal totalScore;
    private LocalDateTime startTime;
    private LocalDateTime endTime;
    private Boolean submitted;
}
