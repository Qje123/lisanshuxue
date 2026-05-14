package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class ChapterResourceVO {

    private Long id;
    private Long chapterId;
    private String resourceType;
    private String title;
    private String resourceUrl;
    private String resourceDesc;
    private Integer sortNo;
    private Integer currentSeconds;
    private Integer durationSeconds;
    private Integer progressPercent;
    private String progressStatus;
}
