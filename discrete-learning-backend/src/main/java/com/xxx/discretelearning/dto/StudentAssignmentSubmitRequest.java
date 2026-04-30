package com.xxx.discretelearning.dto;

import lombok.Data;

import java.util.List;

@Data
public class StudentAssignmentSubmitRequest {

    private String answerContent;

    private List<String> imageUrls;
}
