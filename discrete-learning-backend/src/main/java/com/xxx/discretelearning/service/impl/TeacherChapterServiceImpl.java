package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.TeacherChapterCreateRequest;
import com.xxx.discretelearning.dto.TeacherChapterResourceRequest;
import com.xxx.discretelearning.dto.TeacherChapterUpdateRequest;
import com.xxx.discretelearning.entity.Assignment;
import com.xxx.discretelearning.entity.Chapter;
import com.xxx.discretelearning.entity.ChapterResource;
import com.xxx.discretelearning.entity.Question;
import com.xxx.discretelearning.mapper.AssignmentMapper;
import com.xxx.discretelearning.mapper.ChapterMapper;
import com.xxx.discretelearning.mapper.ChapterResourceMapper;
import com.xxx.discretelearning.mapper.QuestionMapper;
import com.xxx.discretelearning.service.TeacherChapterService;
import com.xxx.discretelearning.vo.ChapterResourceVO;
import com.xxx.discretelearning.vo.ChapterVO;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;
import org.springframework.web.util.UriComponentsBuilder;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class TeacherChapterServiceImpl implements TeacherChapterService {

    private final ChapterMapper chapterMapper;
    private final ChapterResourceMapper chapterResourceMapper;
    private final AssignmentMapper assignmentMapper;
    private final QuestionMapper questionMapper;

    public TeacherChapterServiceImpl(ChapterMapper chapterMapper,
                                     ChapterResourceMapper chapterResourceMapper,
                                     AssignmentMapper assignmentMapper,
                                     QuestionMapper questionMapper) {
        this.chapterMapper = chapterMapper;
        this.chapterResourceMapper = chapterResourceMapper;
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
        List<TeacherChapterResourceRequest> resources = normalizeResourceRequests(request.getResources());
        chapter.setCreateTime(LocalDateTime.now());
        chapter.setUpdateTime(LocalDateTime.now());
        chapterMapper.insert(chapter);
        saveResources(chapter.getId(), resources);
        return toVO(chapter, loadResourceVOs(chapter.getId()));
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void update(Long teacherId, Long chapterId, TeacherChapterUpdateRequest request) {
        Chapter chapter = requireOwnedChapter(teacherId, chapterId);
        chapter.setTitle(request.getTitle());
        chapter.setContent(request.getContent());
        chapter.setSortNo(request.getSortNo());
        List<TeacherChapterResourceRequest> resources = normalizeResourceRequests(request.getResources());
        LocalDateTime now = LocalDateTime.now();
        chapter.setUpdateTime(now);
        chapterMapper.updateById(chapter);
        deleteResources(chapterId);
        saveResources(chapterId, resources);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void delete(Long teacherId, Long chapterId) {
        requireOwnedChapter(teacherId, chapterId);
        validateChapterCanDelete(chapterId);
        deleteResources(chapterId);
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
        List<Chapter> chapters = chapterMapper.selectList(wrapper);
        Map<Long, List<ChapterResourceVO>> resourceMap = loadResourceMap(chapters);
        return chapters.stream()
                .map(chapter -> toVO(chapter, resourceMap.getOrDefault(chapter.getId(), List.of())))
                .toList();
    }

    @Override
    public ChapterVO getById(Long teacherId, Long chapterId) {
        Chapter chapter = requireOwnedChapter(teacherId, chapterId);
        return toVO(chapter, loadResourceVOs(chapterId));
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

    private ChapterVO toVO(Chapter chapter, List<ChapterResourceVO> resources) {
        return new ChapterVO(
                chapter.getId(),
                chapter.getTitle(),
                chapter.getContent(),
                chapter.getSortNo(),
                chapter.getTeacherId(),
                resources,
                chapter.getCreateTime(),
                chapter.getUpdateTime()
        );
    }

    private List<TeacherChapterResourceRequest> normalizeResourceRequests(List<TeacherChapterResourceRequest> resources) {
        List<TeacherChapterResourceRequest> candidates = resources == null ? List.of() : resources;
        List<TeacherChapterResourceRequest> normalizedResources = new ArrayList<>();
        for (int i = 0; i < candidates.size(); i++) {
            TeacherChapterResourceRequest resource = candidates.get(i);
            if (resource == null || !StringUtils.hasText(resource.getResourceUrl())) {
                continue;
            }
            TeacherChapterResourceRequest normalized = new TeacherChapterResourceRequest();
            normalized.setResourceType(normalizeResourceType(resource.getResourceType()));
            normalized.setTitle(normalizeText(resource.getTitle()));
            normalized.setResourceUrl(normalizeText(resource.getResourceUrl()));
            normalized.setResourceDesc(normalizeText(resource.getResourceDesc()));
            normalized.setSortNo(resource.getSortNo() == null || resource.getSortNo() < 1 ? i + 1 : resource.getSortNo());
            validateResourceFields(normalized);
            normalizedResources.add(normalized);
        }
        return normalizedResources;
    }

    private void validateResourceFields(TeacherChapterResourceRequest resource) {
        try {
            UriComponentsBuilder.fromHttpUrl(resource.getResourceUrl()).build();
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(Constants.BAD_REQUEST_CODE, "资源链接格式不正确，仅支持http或https链接");
        }
        if (!StringUtils.hasText(resource.getTitle())) {
            throw new BusinessException(Constants.BAD_REQUEST_CODE, "上传视频后必须填写视频标题");
        }
    }

    private void saveResources(Long chapterId, List<TeacherChapterResourceRequest> resources) {
        LocalDateTime now = LocalDateTime.now();
        for (int i = 0; i < resources.size(); i++) {
            TeacherChapterResourceRequest request = resources.get(i);
            ChapterResource resource = new ChapterResource();
            resource.setChapterId(chapterId);
            resource.setResourceType(request.getResourceType());
            resource.setTitle(request.getTitle());
            resource.setResourceUrl(request.getResourceUrl());
            resource.setResourceDesc(request.getResourceDesc());
            resource.setSortNo(request.getSortNo() == null ? i + 1 : request.getSortNo());
            resource.setCreateTime(now);
            resource.setUpdateTime(now);
            chapterResourceMapper.insert(resource);
        }
    }

    private void deleteResources(Long chapterId) {
        chapterResourceMapper.delete(new LambdaQueryWrapper<ChapterResource>().eq(ChapterResource::getChapterId, chapterId));
    }

    private Map<Long, List<ChapterResourceVO>> loadResourceMap(List<Chapter> chapters) {
        if (chapters.isEmpty()) {
            return Map.of();
        }
        Set<Long> chapterIds = chapters.stream().map(Chapter::getId).collect(Collectors.toSet());
        return chapterResourceMapper.selectList(new LambdaQueryWrapper<ChapterResource>()
                        .in(ChapterResource::getChapterId, chapterIds)
                        .orderByAsc(ChapterResource::getSortNo)
                        .orderByAsc(ChapterResource::getCreateTime))
                .stream()
                .map(this::toResourceVO)
                .collect(Collectors.groupingBy(ChapterResourceVO::getChapterId));
    }

    private List<ChapterResourceVO> loadResourceVOs(Long chapterId) {
        return chapterResourceMapper.selectList(new LambdaQueryWrapper<ChapterResource>()
                        .eq(ChapterResource::getChapterId, chapterId)
                        .orderByAsc(ChapterResource::getSortNo)
                        .orderByAsc(ChapterResource::getCreateTime))
                .stream()
                .map(this::toResourceVO)
                .toList();
    }

    private ChapterResourceVO toResourceVO(ChapterResource resource) {
        return new ChapterResourceVO(
                resource.getId(),
                resource.getChapterId(),
                resource.getResourceType(),
                resource.getTitle(),
                resource.getResourceUrl(),
                resource.getResourceDesc(),
                resource.getSortNo(),
                0,
                0,
                0,
                "NOT_STARTED"
        );
    }

    private String normalizeResourceType(String value) {
        return StringUtils.hasText(value) ? value.trim().toUpperCase() : "VIDEO";
    }

    private String normalizeText(String value) {
        return StringUtils.hasText(value) ? value.trim() : null;
    }
}
