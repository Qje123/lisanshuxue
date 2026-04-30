package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

@Data
@AllArgsConstructor
public class StudentPaperDetailVO {

    private Long id;
    private String title;
    private Integer durationMinutes;
    private BigDecimal totalScore;
    private LocalDateTime startTime;
    private LocalDateTime endTime;
    private LocalDateTime deadlineTime;
    private String recordStatus;
    private List<StudentPaperQuestionVO> questions;
}
