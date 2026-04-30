package com.xxx.discretelearning.service;

import com.xxx.discretelearning.vo.ChapterVO;

import java.util.List;

public interface StudentChapterService {

    List<ChapterVO> list(String keyword);

    ChapterVO getById(Long chapterId);
}
