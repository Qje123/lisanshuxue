package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.TeacherChapterCreateRequest;
import com.xxx.discretelearning.dto.TeacherChapterUpdateRequest;
import com.xxx.discretelearning.entity.Assignment;
import com.xxx.discretelearning.entity.Chapter;
import com.xxx.discretelearning.entity.Question;
import com.xxx.discretelearning.mapper.AssignmentMapper;
import com.xxx.discretelearning.mapper.ChapterMapper;
import com.xxx.discretelearning.mapper.QuestionMapper;
import com.xxx.discretelearning.service.TeacherChapterService;
import com.xxx.discretelearning.vo.ChapterVO;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;
import org.springframework.web.util.UriComponentsBuilder;

import java.time.LocalDateTime;
import java.util.List;

@Service
public class TeacherChapterServiceImpl implements TeacherChapterService {

    private final ChapterMapper chapterMapper;
    private final AssignmentMapper assignmentMapper;
    private final QuestionMapper questionMapper;

    public TeacherChapterServiceImpl(ChapterMapper chapterMapper,
                                     AssignmentMapper assignmentMapper,
                                     QuestionMapper questionMapper) {
        this.chapterMapper = chapterMapper;
        this.assignmentMapper = assignmentMapper;
        this.questionMapper = questionMapper;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public ChapterVO create(Long teacherId, TeacherChapterCreateRequest request) {
        Chapter chapter = new Chapter();
        chapter.setTitle(request.getTitle());
        chapter.setContent(request.getContent());
        chapter.setSortNo(request.getSortNo());
        chapter.setTeacherId(teacherId);
        applyVideoFields(chapter, request.getVideoTitle(), request.getVideoUrl(), request.getVideoDesc());
        chapter.setCreateTime(LocalDateTime.now());
        chapter.setUpdateTime(LocalDateTime.now());
        chapterMapper.insert(chapter);
        return toVO(chapter);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void update(Long teacherId, Long chapterId, TeacherChapterUpdateRequest request) {
        Chapter chapter = requireOwnedChapter(teacherId, chapterId);
        chapter.setTitle(request.getTitle());
        chapter.setContent(request.getContent());
        chapter.setSortNo(request.getSortNo());
        applyVideoFields(chapter, request.getVideoTitle(), request.getVideoUrl(), request.getVideoDesc());
        chapter.setUpdateTime(LocalDateTime.now());
        chapterMapper.updateById(chapter);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void delete(Long teacherId, Long chapterId) {
        requireOwnedChapter(teacherId, chapterId);
        validateChapterCanDelete(chapterId);
        chapterMapper.deleteById(chapterId);
    }

    @Override
    public List<ChapterVO> list(Long teacherId, String keyword) {
        LambdaQueryWrapper<Chapter> wrapper = new LambdaQueryWrapper<Chapter>()
                .eq(Chapter::getTeacherId, teacherId)
                .orderByAsc(Chapter::getSortNo)
                .orderByAsc(Chapter::getCreateTime);
        if (StringUtils.hasText(keyword)) {
            wrapper.like(Chapter::getTitle, keyword);
        }
        return chapterMapper.selectList(wrapper).stream().map(this::toVO).toList();
    }

    @Override
    public ChapterVO getById(Long teacherId, Long chapterId) {
        return toVO(requireOwnedChapter(teacherId, chapterId));
    }

    private Chapter requireOwnedChapter(Long teacherId, Long chapterId) {
        Chapter chapter = chapterMapper.selectOne(new LambdaQueryWrapper<Chapter>()
                .eq(Chapter::getId, chapterId)
                .eq(Chapter::getTeacherId, teacherId)
                .last("LIMIT 1"));
        if (chapter == null) {
            throw new BusinessException("章节不存在或无权限操作");
        }
        return chapter;
    }

    private void validateChapterCanDelete(Long chapterId) {
        Long assignmentCount = assignmentMapper.selectCount(
                new LambdaQueryWrapper<Assignment>().eq(Assignment::getChapterId, chapterId));
        Long questionCount = questionMapper.selectCount(
                new LambdaQueryWrapper<Question>().eq(Question::getChapterId, chapterId));
        if ((assignmentCount != null && assignmentCount > 0)
                || (questionCount != null && questionCount > 0)) {
            throw new BusinessException(Constants.BAD_REQUEST_CODE, "该章节已被作业或题目使用，不能删除");
        }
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

    private void applyVideoFields(Chapter chapter, String videoTitle, String videoUrl, String videoDesc) {
        String normalizedVideoTitle = normalizeText(videoTitle);
        String normalizedVideoUrl = normalizeText(videoUrl);
        String normalizedVideoDesc = normalizeText(videoDesc);
        validateVideoFields(normalizedVideoTitle, normalizedVideoUrl, normalizedVideoDesc);
        chapter.setVideoTitle(normalizedVideoTitle);
        chapter.setVideoUrl(normalizedVideoUrl);
        chapter.setVideoDesc(normalizedVideoDesc);
    }

    private void validateVideoFields(String videoTitle, String videoUrl, String videoDesc) {
        if (!StringUtils.hasText(videoUrl)) {
            return;
        }
        try {
            UriComponentsBuilder.fromHttpUrl(videoUrl).build();
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(Constants.BAD_REQUEST_CODE, "视频链接格式不正确，仅支持http或https链接");
        }
        if (!StringUtils.hasText(videoTitle)) {
            throw new BusinessException(Constants.BAD_REQUEST_CODE, "填写视频链接时必须同时填写视频标题");
        }
        if (StringUtils.hasText(videoDesc) && !StringUtils.hasText(videoTitle)) {
            throw new BusinessException(Constants.BAD_REQUEST_CODE, "填写视频说明时必须同时填写视频标题");
        }
    }

    private String normalizeText(String value) {
        return StringUtils.hasText(value) ? value.trim() : null;
    }
}
