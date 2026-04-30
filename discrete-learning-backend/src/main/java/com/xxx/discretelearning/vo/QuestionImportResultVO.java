package com.xxx.discretelearning.vo;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.util.List;

@Data
@AllArgsConstructor
public class QuestionImportResultVO {

    private Integer totalCount;
    private Integer successCount;
    private Integer failureCount;
    private List<String> failureMessages;
}
