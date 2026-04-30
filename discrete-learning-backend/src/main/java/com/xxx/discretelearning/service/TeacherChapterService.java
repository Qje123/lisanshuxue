package com.xxx.discretelearning.service;

import com.xxx.discretelearning.dto.TeacherChapterCreateRequest;
import com.xxx.discretelearning.dto.TeacherChapterUpdateRequest;
import com.xxx.discretelearning.vo.ChapterVO;

import java.util.List;

public interface TeacherChapterService {

    ChapterVO create(Long teacherId, TeacherChapterCreateRequest request);

    void update(Long teacherId, Long chapterId, TeacherChapterUpdateRequest request);

    void delete(Long teacherId, Long chapterId);

    List<ChapterVO> list(Long teacherId, String keyword);

    ChapterVO getById(Long teacherId, Long chapterId);
}
