package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.entity.Chapter;
import com.xxx.discretelearning.entity.ChapterResource;
import com.xxx.discretelearning.entity.ClassInfo;
import com.xxx.discretelearning.entity.StudentVideoProgress;
import com.xxx.discretelearning.entity.SysUser;
import com.xxx.discretelearning.mapper.ChapterMapper;
import com.xxx.discretelearning.mapper.ChapterResourceMapper;
import com.xxx.discretelearning.mapper.ClassInfoMapper;
import com.xxx.discretelearning.mapper.StudentVideoProgressMapper;
import com.xxx.discretelearning.mapper.SysUserMapper;
import com.xxx.discretelearning.service.StudentChapterService;
import com.xxx.discretelearning.vo.ChapterResourceVO;
import com.xxx.discretelearning.vo.ChapterVO;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class StudentChapterServiceImpl implements StudentChapterService {

    private final ChapterMapper chapterMapper;
    private final ChapterResourceMapper chapterResourceMapper;
    private final StudentVideoProgressMapper studentVideoProgressMapper;
    private final ClassInfoMapper classInfoMapper;
    private final SysUserMapper sysUserMapper;

    public StudentChapterServiceImpl(ChapterMapper chapterMapper,
                                     ChapterResourceMapper chapterResourceMapper,
                                     StudentVideoProgressMapper studentVideoProgressMapper,
                                     ClassInfoMapper classInfoMapper,
                                     SysUserMapper sysUserMapper) {
        this.chapterMapper = chapterMapper;
        this.chapterResourceMapper = chapterResourceMapper;
        this.studentVideoProgressMapper = studentVideoProgressMapper;
        this.classInfoMapper = classInfoMapper;
        this.sysUserMapper = sysUserMapper;
    }

    @Override
    public List<ChapterVO> list(Long studentId, String keyword) {
        Set<Long> teacherIds = resolveTeacherIds(studentId);
        if (teacherIds.isEmpty()) {
            return List.of();
        }
        LambdaQueryWrapper<Chapter> wrapper = new LambdaQueryWrapper<Chapter>()
                .in(Chapter::getTeacherId, teacherIds)
                .orderByAsc(Chapter::getSortNo)
                .orderByAsc(Chapter::getCreateTime);
        if (StringUtils.hasText(keyword)) {
            wrapper.like(Chapter::getTitle, keyword);
        }
        List<Chapter> chapters = chapterMapper.selectList(wrapper);
        Map<Long, List<ChapterResourceVO>> resourceMap = loadResourceMap(chapters);
        Map<Long, StudentVideoProgress> progressMap = loadProgressMap(studentId, resourceMap);
        return chapters.stream()
                .map(chapter -> toVO(chapter, applyProgress(resourceMap.getOrDefault(chapter.getId(), List.of()), progressMap)))
                .toList();
    }

    @Override
    public ChapterVO getById(Long studentId, Long chapterId) {
        Chapter chapter = chapterMapper.selectById(chapterId);
        if (chapter == null) {
            throw new BusinessException("章节不存在");
        }
        Set<Long> teacherIds = resolveTeacherIds(studentId);
        if (teacherIds.isEmpty() || !teacherIds.contains(chapter.getTeacherId())) {
            throw new BusinessException("无权查看该章节");
        }
        List<ChapterResourceVO> resources = loadResourceVOs(chapterId);
        return toVO(chapter, applyProgress(resources, loadProgressMap(studentId, resources)));
    }

    private Set<Long> resolveTeacherIds(Long studentId) {
        SysUser student = sysUserMapper.selectById(studentId);
        if (student == null || student.getClassId() == null) {
            return Set.of();
        }
        ClassInfo classInfo = classInfoMapper.selectById(student.getClassId());
        if (classInfo == null || classInfo.getTeacherId() == null) {
            return Set.of();
        }
        return Set.of(classInfo.getTeacherId());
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

    private Map<Long, StudentVideoProgress> loadProgressMap(Long studentId, Map<Long, List<ChapterResourceVO>> resourceMap) {
        List<ChapterResourceVO> resources = resourceMap.values().stream()
                .flatMap(List::stream)
                .toList();
        return loadProgressMap(studentId, resources);
    }

    private Map<Long, StudentVideoProgress> loadProgressMap(Long studentId, List<ChapterResourceVO> resources) {
        Set<Long> resourceIds = resources.stream()
                .map(ChapterResourceVO::getId)
                .filter(id -> id != null)
                .collect(Collectors.toSet());
        if (resourceIds.isEmpty()) {
            return Map.of();
        }
        return studentVideoProgressMapper.selectList(new LambdaQueryWrapper<StudentVideoProgress>()
                        .eq(StudentVideoProgress::getStudentId, studentId)
                        .in(StudentVideoProgress::getResourceId, resourceIds))
                .stream()
                .collect(Collectors.toMap(StudentVideoProgress::getResourceId, Function.identity()));
    }

    private List<ChapterResourceVO> applyProgress(List<ChapterResourceVO> resources, Map<Long, StudentVideoProgress> progressMap) {
        resources.forEach(resource -> {
            StudentVideoProgress progress = resource.getId() == null ? null : progressMap.get(resource.getId());
            if (progress == null) {
                resource.setCurrentSeconds(0);
                resource.setDurationSeconds(0);
                resource.setProgressPercent(0);
                resource.setProgressStatus("NOT_STARTED");
                return;
            }
            resource.setCurrentSeconds(normalizeSeconds(progress.getCurrentSeconds()));
            resource.setDurationSeconds(normalizeSeconds(progress.getDurationSeconds()));
            resource.setProgressPercent(normalizePercent(progress.getProgressPercent()));
            resource.setProgressStatus(progress.getStatus());
        });
        return resources;
    }

    private int normalizeSeconds(Integer value) {
        return value == null || value < 0 ? 0 : value;
    }

    private int normalizePercent(Integer value) {
        if (value == null || value < 0) {
            return 0;
        }
        return Math.min(value, 100);
    }
}