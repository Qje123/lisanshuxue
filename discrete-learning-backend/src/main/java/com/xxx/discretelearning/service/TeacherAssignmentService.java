package com.xxx.discretelearning.service;

import com.xxx.discretelearning.dto.TeacherAssignmentCreateRequest;
import com.xxx.discretelearning.dto.TeacherAssignmentGradeRequest;
import com.xxx.discretelearning.dto.TeacherAssignmentUpdateRequest;
import com.xxx.discretelearning.vo.TeacherAssignmentSubmissionDetailVO;
import com.xxx.discretelearning.vo.TeacherAssignmentSubmissionVO;
import com.xxx.discretelearning.vo.TeacherAssignmentVO;

import java.util.List;

public interface TeacherAssignmentService {

    TeacherAssignmentVO create(Long teacherId, TeacherAssignmentCreateRequest request);

    void update(Long teacherId, Long assignmentId, TeacherAssignmentUpdateRequest request);

    void delete(Long teacherId, Long assignmentId);

    List<TeacherAssignmentVO> list(Long teacherId, Long classId, Long chapterId, String keyword);

    TeacherAssignmentVO getById(Long teacherId, Long assignmentId);

    List<TeacherAssignmentSubmissionVO> submissions(Long teacherId, Long assignmentId);

    TeacherAssignmentSubmissionDetailVO submissionDetail(Long teacherId, Long submissionId);

    void grade(Long teacherId, Long submissionId, TeacherAssignmentGradeRequest request);
}
