package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@AllArgsConstructor
public class ChapterVO {

    private Long id;
    private String title;
    private String content;
    private Integer sortNo;
    private Long teacherId;
    private String videoTitle;
    private String videoUrl;
    private String videoDesc;
    private LocalDateTime createTime;
    private LocalDateTime updateTime;
}
