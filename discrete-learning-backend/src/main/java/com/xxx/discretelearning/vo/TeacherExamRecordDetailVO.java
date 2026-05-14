package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

@Data
@AllArgsConstructor
public class TeacherExamRecordDetailVO {

    private Long recordId;
    private Long paperId;
    private String studentName;
    private String paperTitle;
    private BigDecimal totalScore;
    private BigDecimal paperTotalScore;
    private LocalDateTime submitTime;
    private String status;
    private List<TeacherExamAnswerDetailVO> answers;
}
