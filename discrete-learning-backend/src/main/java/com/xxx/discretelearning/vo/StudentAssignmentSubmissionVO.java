package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

@Data
@AllArgsConstructor
public class StudentAssignmentSubmissionVO {

    private Long submissionId;
    private Long assignmentId;
    private String answerContent;
    private List<String> imageUrls;
    private LocalDateTime submitTime;
    private BigDecimal score;
    private String comment;
    private Long gradedBy;
    private LocalDateTime gradedTime;
    private String status;
}
