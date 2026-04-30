package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.entity.Chapter;
import com.xxx.discretelearning.mapper.ChapterMapper;
import com.xxx.discretelearning.service.StudentChapterService;
import com.xxx.discretelearning.vo.ChapterVO;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.util.List;

@Service
public class StudentChapterServiceImpl implements StudentChapterService {

    private final ChapterMapper chapterMapper;

    public StudentChapterServiceImpl(ChapterMapper chapterMapper) {
        this.chapterMapper = chapterMapper;
    }

    @Override
    public List<ChapterVO> list(String keyword) {
        LambdaQueryWrapper<Chapter> wrapper = new LambdaQueryWrapper<Chapter>()
                .orderByAsc(Chapter::getSortNo)
                .orderByAsc(Chapter::getCreateTime);
        if (StringUtils.hasText(keyword)) {
            wrapper.like(Chapter::getTitle, keyword);
        }
        return chapterMapper.selectList(wrapper).stream().map(this::toVO).toList();
    }

    @Override
    public ChapterVO getById(Long chapterId) {
        Chapter chapter = chapterMapper.selectById(chapterId);
        if (chapter == null) {
            throw new BusinessException("章节不存在");
        }
        return toVO(chapter);
    }

    private ChapterVO toVO(Chapter chapter) {
        return new ChapterVO(
                chapter.getId(),
                chapter.getTitle(),
                chapter.getContent(),
                chapter.getSortNo(),
                chapter.getTeacherId(),
                chapter.getVideoTitle(),
                chapter.getVideoUrl(),
                chapter.getVideoDesc(),
                chapter.getCreateTime(),
                chapter.getUpdateTime()
        );
    }
}
