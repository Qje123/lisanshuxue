package com.xxx.discretelearning.service;

import com.xxx.discretelearning.dto.StudentAssignmentSubmitRequest;
import com.xxx.discretelearning.vo.StudentAssignmentSubmissionVO;
import com.xxx.discretelearning.vo.StudentAssignmentVO;

import java.util.List;

public interface StudentAssignmentService {

    List<StudentAssignmentVO> list(Long studentId);

    StudentAssignmentVO getById(Long studentId, Long assignmentId);

    void submit(Long studentId, Long assignmentId, StudentAssignmentSubmitRequest request);

    StudentAssignmentSubmissionVO mySubmission(Long studentId, Long assignmentId);
}
