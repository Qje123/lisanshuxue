package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.entity.Chapter;
import com.xxx.discretelearning.entity.ClassInfo;
import com.xxx.discretelearning.entity.ClassMember;
import com.xxx.discretelearning.mapper.ChapterMapper;
import com.xxx.discretelearning.mapper.ClassInfoMapper;
import com.xxx.discretelearning.mapper.ClassMemberMapper;
import com.xxx.discretelearning.service.StudentChapterService;
import com.xxx.discretelearning.vo.ChapterVO;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;

import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

@Service
public class StudentChapterServiceImpl implements StudentChapterService {

    private final ChapterMapper chapterMapper;
    private final ClassMemberMapper classMemberMapper;
    private final ClassInfoMapper classInfoMapper;

    public StudentChapterServiceImpl(ChapterMapper chapterMapper,
                                     ClassMemberMapper classMemberMapper,
                                     ClassInfoMapper classInfoMapper) {
        this.chapterMapper = chapterMapper;
        this.classMemberMapper = classMemberMapper;
        this.classInfoMapper = classInfoMapper;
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
        return chapterMapper.selectList(wrapper).stream().map(this::toVO).toList();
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
        return toVO(chapter);
    }

    private Set<Long> resolveTeacherIds(Long studentId) {
        List<ClassMember> memberships = classMemberMapper.selectList(new LambdaQueryWrapper<ClassMember>()
                .eq(ClassMember::getStudentId, studentId));
        if (memberships.isEmpty()) {
            return Set.of();
        }
        Set<Long> classIds = memberships.stream()
                .map(ClassMember::getClassId)
                .collect(Collectors.toSet());
        return classInfoMapper.selectBatchIds(classIds).stream()
                .map(ClassInfo::getTeacherId)
                .filter(java.util.Objects::nonNull)
                .collect(Collectors.toSet());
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
