package com.xxx.discretelearning.service;

import com.xxx.discretelearning.dto.StudentExamSubmitRequest;
import com.xxx.discretelearning.vo.StudentExamRecordDetailVO;
import com.xxx.discretelearning.vo.StudentExamRecordVO;
import com.xxx.discretelearning.vo.StudentExamSubmitVO;
import com.xxx.discretelearning.vo.StudentPaperDetailVO;
import com.xxx.discretelearning.vo.StudentPaperVO;

import java.util.List;

public interface StudentExamService {

    List<StudentPaperVO> listAvailablePapers(Long studentId);

    StudentPaperDetailVO getPaperDetail(Long studentId, Long paperId);

    StudentExamSubmitVO submitExam(Long studentId, StudentExamSubmitRequest request);

    List<StudentExamRecordVO> listMyRecords(Long studentId);

    StudentExamRecordDetailVO getMyRecordDetail(Long studentId, Long recordId);
}
