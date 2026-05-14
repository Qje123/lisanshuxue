package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.LocalDateTime;
import java.util.List;

@Data
@AllArgsConstructor
public class ChapterVO {

    private Long id;
    private String title;
    private String content;
    private Integer sortNo;
    private Long teacherId;
    private List<ChapterResourceVO> resources;
    private LocalDateTime createTime;
    private LocalDateTime updateTime;
}
