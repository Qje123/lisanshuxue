package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

@Data
@AllArgsConstructor
public class StudentExamRecordDetailVO {

    private Long recordId;
    private Long paperId;
    private String paperTitle;
    private Integer durationMinutes;
    private BigDecimal paperTotalScore;
    private BigDecimal totalScore;
    private LocalDateTime submitTime;
    private String status;
    private List<StudentExamAnswerDetailVO> answers;
}
