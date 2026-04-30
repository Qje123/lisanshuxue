package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class TeacherExamPaperResultVO {

    private Long paperId;
    private Long classId;
    private String className;
    private String title;
    private Integer durationMinutes;
    private String status;
    private BigDecimal totalScore;
    private LocalDateTime startTime;
    private LocalDateTime endTime;
    private Integer participantCount;
    private BigDecimal averageScore;
    private BigDecimal maxScore;
    private BigDecimal minScore;
}
