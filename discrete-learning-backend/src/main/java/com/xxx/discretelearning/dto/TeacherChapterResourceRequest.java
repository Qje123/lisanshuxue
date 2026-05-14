package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class TeacherChapterResourceRequest {

    @Size(max = 20, message = "resourceType长度不能超过20")
    private String resourceType;

    @Size(max = 100, message = "title长度不能超过100")
    private String title;

    @Size(max = 500, message = "resourceUrl长度不能超过500")
    private String resourceUrl;

    @Size(max = 255, message = "resourceDesc长度不能超过255")
    private String resourceDesc;

    private Integer sortNo;
}
