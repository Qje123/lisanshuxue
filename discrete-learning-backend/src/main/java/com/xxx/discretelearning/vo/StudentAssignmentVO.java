package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class StudentAssignmentVO {

    private Long id;
    private Long classId;
    private String className;
    private Long chapterId;
    private String chapterTitle;
    private Long teacherId;
    private String title;
    private String content;
    private LocalDateTime startTime;
    private LocalDateTime endTime;
    private String status;
    private LocalDateTime createTime;
    private Boolean submitted;
    private String submissionStatus;
    private String submissionStatusText;
}
