package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class AdminClassVO {

    private Long id;
    private String className;
    private Long teacherId;
    private String teacherName;
    private Long studentCount;
    private LocalDateTime createTime;
}
