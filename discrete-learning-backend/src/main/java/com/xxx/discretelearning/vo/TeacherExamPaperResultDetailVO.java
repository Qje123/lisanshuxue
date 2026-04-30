package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

@Data
@AllArgsConstructor
public class TeacherExamPaperResultDetailVO {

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
    private List<TeacherExamRecordVO> records;
}
