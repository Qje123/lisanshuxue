package com.xxx.discretelearning.service;

import com.xxx.discretelearning.dto.TeacherPaperCreateRequest;
import com.xxx.discretelearning.dto.TeacherPaperQuestionsSaveRequest;
import com.xxx.discretelearning.dto.TeacherPaperUpdateRequest;
import com.xxx.discretelearning.vo.PaperDetailVO;
import com.xxx.discretelearning.vo.PaperQuestionVO;
import com.xxx.discretelearning.vo.PaperVO;

import java.util.List;

public interface PaperService {

    List<PaperVO> create(Long teacherId, TeacherPaperCreateRequest request);

    void update(Long teacherId, Long paperId, TeacherPaperUpdateRequest request);

    List<PaperVO> list(Long teacherId, Long classId, String status, String keyword);

    PaperDetailVO getById(Long teacherId, Long paperId);

    void delete(Long teacherId, Long paperId);

    void saveQuestions(Long teacherId, Long paperId, TeacherPaperQuestionsSaveRequest request);

    List<PaperQuestionVO> listQuestions(Long teacherId, Long paperId);

    int syncQuestionsToBatch(Long teacherId, Long paperId);

    int syncQuestionsAndPublishBatch(Long teacherId, Long paperId);

    void publish(Long teacherId, Long paperId);

    void withdraw(Long teacherId, Long paperId);

    void cancel(Long teacherId, Long paperId);
}
