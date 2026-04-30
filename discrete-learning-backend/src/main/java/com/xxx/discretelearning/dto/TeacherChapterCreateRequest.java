package com.xxx.discretelearning.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class TeacherChapterCreateRequest {

    @NotBlank(message = "title不能为空")
    @Size(max = 100, message = "title长度不能超过100")
    private String title;

    @NotBlank(message = "content不能为空")
    private String content;

    @NotNull(message = "sortNo不能为空")
    private Integer sortNo;

    @Size(max = 100, message = "videoTitle长度不能超过100")
    private String videoTitle;

    @Size(max = 500, message = "videoUrl长度不能超过500")
    private String videoUrl;

    @Size(max = 255, message = "videoDesc长度不能超过255")
    private String videoDesc;
}
