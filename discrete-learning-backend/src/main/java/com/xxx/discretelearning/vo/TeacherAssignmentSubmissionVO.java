package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class TeacherAssignmentSubmissionVO {

    private Long submissionId;
    private Long studentId;
    private String studentName;
    private String username;
    private String realName;
    private String phone;
    private LocalDateTime submitTime;
    private BigDecimal score;
    private String status;
    private LocalDateTime gradedTime;
}
