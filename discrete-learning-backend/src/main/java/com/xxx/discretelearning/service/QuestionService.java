package com.xxx.discretelearning.service;

import com.xxx.discretelearning.dto.TeacherQuestionCreateRequest;
import com.xxx.discretelearning.dto.TeacherQuestionUpdateRequest;
import com.xxx.discretelearning.vo.QuestionImportResultVO;
import com.xxx.discretelearning.vo.QuestionVO;
import org.springframework.web.multipart.MultipartFile;

import java.math.BigDecimal;
import java.util.List;

public interface QuestionService {

    QuestionVO create(Long teacherId, TeacherQuestionCreateRequest request);

    void update(Long teacherId, Long questionId, TeacherQuestionUpdateRequest request);

    void delete(Long teacherId, Long questionId);

    List<QuestionVO> list(Long teacherId, Long chapterId, String questionType, BigDecimal score, String keyword);

    QuestionVO getById(Long teacherId, Long questionId);

    QuestionImportResultVO importCsv(Long teacherId, MultipartFile file);
}
