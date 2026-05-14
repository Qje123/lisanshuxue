package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class TeacherExamRecordVO {

    private Long recordId;
    private Long studentId;
    private String studentName;
    private BigDecimal totalScore;
    private BigDecimal paperTotalScore;
    private LocalDateTime submitTime;
    private String status;
}
