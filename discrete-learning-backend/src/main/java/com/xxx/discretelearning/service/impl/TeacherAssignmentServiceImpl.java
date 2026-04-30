package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.TeacherAssignmentCreateRequest;
import com.xxx.discretelearning.dto.TeacherAssignmentGradeRequest;
import com.xxx.discretelearning.dto.TeacherAssignmentUpdateRequest;
import com.xxx.discretelearning.entity.Assignment;
import com.xxx.discretelearning.entity.AssignmentSubmit;
import com.xxx.discretelearning.entity.Chapter;
import com.xxx.discretelearning.entity.ClassInfo;
import com.xxx.discretelearning.entity.SysUser;
import com.xxx.discretelearning.mapper.AssignmentMapper;
import com.xxx.discretelearning.mapper.AssignmentSubmitMapper;
import com.xxx.discretelearning.mapper.ChapterMapper;
import com.xxx.discretelearning.mapper.ClassInfoMapper;
import com.xxx.discretelearning.mapper.SysUserMapper;
import com.xxx.discretelearning.service.TeacherAssignmentService;
import com.xxx.discretelearning.vo.TeacherAssignmentSubmissionDetailVO;
import com.xxx.discretelearning.vo.TeacherAssignmentSubmissionVO;
import com.xxx.discretelearning.vo.TeacherAssignmentVO;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class TeacherAssignmentServiceImpl implements TeacherAssignmentService {

    private static final String ASSIGNMENT_STATUS_DRAFT = "DRAFT";
    private static final String ASSIGNMENT_STATUS_PUBLISHED = "PUBLISHED";
    private static final String SUBMISSION_STATUS_GRADED = "GRADED";

    private final AssignmentMapper assignmentMapper;
    private final AssignmentSubmitMapper assignmentSubmitMapper;
    private final ClassInfoMapper classInfoMapper;
    private final ChapterMapper chapterMapper;
    private final SysUserMapper sysUserMapper;
    private final ObjectMapper objectMapper;

    public TeacherAssignmentServiceImpl(AssignmentMapper assignmentMapper,
                                        AssignmentSubmitMapper assignmentSubmitMapper,
                                        ClassInfoMapper classInfoMapper,
                                        ChapterMapper chapterMapper,
                                        SysUserMapper sysUserMapper,
                                        ObjectMapper objectMapper) {
        this.assignmentMapper = assignmentMapper;
        this.assignmentSubmitMapper = assignmentSubmitMapper;
        this.classInfoMapper = classInfoMapper;
        this.chapterMapper = chapterMapper;
        this.sysUserMapper = sysUserMapper;
        this.objectMapper = objectMapper;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public TeacherAssignmentVO create(Long teacherId, TeacherAssignmentCreateRequest request) {
        validateTimeRange(request.getStartTime(), request.getEndTime());
        ClassInfo classInfo = requireOwnedClass(teacherId, request.getClassId());
        Chapter chapter = requireOwnedChapter(teacherId, request.getChapterId());

        Assignment assignment = new Assignment();
        assignment.setClassId(request.getClassId());
        assignment.setChapterId(request.getChapterId());
        assignment.setTeacherId(teacherId);
        assignment.setTitle(request.getTitle());
        assignment.setContent(request.getContent());
        assignment.setStartTime(request.getStartTime());
        assignment.setEndTime(request.getEndTime());
        assignment.setStatus(resolveAssignmentStatus(request.getStatus()));
        assignment.setCreateTime(LocalDateTime.now());
        assignmentMapper.insert(assignment);
        return toAssignmentVO(assignment, classInfo, chapter, 0L);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void update(Long teacherId, Long assignmentId, TeacherAssignmentUpdateRequest request) {
        validateTimeRange(request.getStartTime(), request.getEndTime());
        Assignment assignment = requireOwnedAssignment(teacherId, assignmentId);
        requireOwnedClass(teacherId, request.getClassId());
        requireOwnedChapter(teacherId, request.getChapterId());

        assignment.setClassId(request.getClassId());
        assignment.setChapterId(request.getChapterId());
        assignment.setTitle(request.getTitle());
        assignment.setContent(request.getContent());
        assignment.setStartTime(request.getStartTime());
        assignment.setEndTime(request.getEndTime());
        assignment.setStatus(resolveAssignmentStatus(request.getStatus()));
        assignmentMapper.updateById(assignment);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void delete(Long teacherId, Long assignmentId) {
        requireOwnedAssignment(teacherId, assignmentId);
        assignmentSubmitMapper.delete(new LambdaQueryWrapper<AssignmentSubmit>()
                .eq(AssignmentSubmit::getAssignmentId, assignmentId));
        assignmentMapper.deleteById(assignmentId);
    }

    @Override
    public List<TeacherAssignmentVO> list(Long teacherId, Long classId, Long chapterId, String keyword) {
        LambdaQueryWrapper<Assignment> wrapper = new LambdaQueryWrapper<Assignment>()
                .eq(Assignment::getTeacherId, teacherId)
                .orderByDesc(Assignment::getCreateTime);
        if (classId != null) {
            wrapper.eq(Assignment::getClassId, classId);
        }
        if (chapterId != null) {
            wrapper.eq(Assignment::getChapterId, chapterId);
        }
        if (StringUtils.hasText(keyword)) {
            wrapper.like(Assignment::getTitle, keyword);
        }

        List<Assignment> assignments = assignmentMapper.selectList(wrapper);
        if (assignments.isEmpty()) {
            return List.of();
        }

        Map<Long, ClassInfo> classMap = loadClassMap(assignments);
        Map<Long, Chapter> chapterMap = loadChapterMap(assignments);

        return assignments.stream().map(assignment -> toAssignmentVO(
                assignment,
                classMap.get(assignment.getClassId()),
                chapterMap.get(assignment.getChapterId()),
                countSubmissions(assignment.getId())
        )).toList();
    }

    @Override
    public TeacherAssignmentVO getById(Long teacherId, Long assignmentId) {
        Assignment assignment = requireOwnedAssignment(teacherId, assignmentId);
        ClassInfo classInfo = classInfoMapper.selectById(assignment.getClassId());
        Chapter chapter = chapterMapper.selectById(assignment.getChapterId());
        return toAssignmentVO(assignment, classInfo, chapter, countSubmissions(assignmentId));
    }

    @Override
    public List<TeacherAssignmentSubmissionVO> submissions(Long teacherId, Long assignmentId) {
        requireOwnedAssignment(teacherId, assignmentId);
        List<AssignmentSubmit> submissions = assignmentSubmitMapper.selectList(
                new LambdaQueryWrapper<AssignmentSubmit>()
                        .eq(AssignmentSubmit::getAssignmentId, assignmentId)
                        .orderByDesc(AssignmentSubmit::getSubmitTime));
        if (submissions.isEmpty()) {
            return List.of();
        }

        Map<Long, SysUser> studentMap = loadStudentMap(submissions);
        return submissions.stream().map(submission -> {
            SysUser student = studentMap.get(submission.getStudentId());
            return new TeacherAssignmentSubmissionVO(
                    submission.getId(),
                    submission.getStudentId(),
                    buildStudentName(student),
                    student == null ? null : student.getUsername(),
                    student == null ? null : student.getRealName(),
                    student == null ? null : student.getPhone(),
                    submission.getSubmitTime(),
                    submission.getScore(),
                    submission.getStatus(),
                    submission.getGradedTime()
            );
        }).toList();
    }

    @Override
    public TeacherAssignmentSubmissionDetailVO submissionDetail(Long teacherId, Long submissionId) {
        AssignmentSubmit submission = requireOwnedSubmission(teacherId, submissionId);
        Assignment assignment = assignmentMapper.selectById(submission.getAssignmentId());
        SysUser student = sysUserMapper.selectById(submission.getStudentId());
        return new TeacherAssignmentSubmissionDetailVO(
                submission.getId(),
                submission.getAssignmentId(),
                assignment == null ? null : assignment.getTitle(),
                submission.getStudentId(),
                student == null ? null : student.getUsername(),
                student == null ? null : student.getRealName(),
                submission.getAnswerContent(),
                parseImageUrls(submission.getImageUrls()),
                submission.getSubmitTime(),
                submission.getScore(),
                submission.getComment(),
                submission.getGradedBy(),
                submission.getGradedTime(),
                submission.getStatus()
        );
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void grade(Long teacherId, Long submissionId, TeacherAssignmentGradeRequest request) {
        AssignmentSubmit submission = requireOwnedSubmission(teacherId, submissionId);
        submission.setScore(request.getScore());
        submission.setComment(request.getComment());
        submission.setGradedBy(teacherId);
        submission.setGradedTime(LocalDateTime.now());
        submission.setStatus(SUBMISSION_STATUS_GRADED);
        assignmentSubmitMapper.updateById(submission);
    }

    private void validateTimeRange(LocalDateTime startTime, LocalDateTime endTime) {
        if (!endTime.isAfter(startTime)) {
            throw new BusinessException("截止时间必须晚于开始时间");
        }
    }

    private String resolveAssignmentStatus(String status) {
        if (!StringUtils.hasText(status)) {
            return ASSIGNMENT_STATUS_PUBLISHED;
        }
        if (ASSIGNMENT_STATUS_DRAFT.equals(status) || ASSIGNMENT_STATUS_PUBLISHED.equals(status)) {
            return status;
        }
        throw new BusinessException("作业状态只允许为DRAFT或PUBLISHED");
    }

    private ClassInfo requireOwnedClass(Long teacherId, Long classId) {
        ClassInfo classInfo = classInfoMapper.selectOne(new LambdaQueryWrapper<ClassInfo>()
                .eq(ClassInfo::getId, classId)
                .eq(ClassInfo::getTeacherId, teacherId)
                .last("LIMIT 1"));
        if (classInfo == null) {
            throw new BusinessException("班级不存在或不属于当前教师");
        }
        return classInfo;
    }

    private Chapter requireOwnedChapter(Long teacherId, Long chapterId) {
        Chapter chapter = chapterMapper.selectOne(new LambdaQueryWrapper<Chapter>()
                .eq(Chapter::getId, chapterId)
                .eq(Chapter::getTeacherId, teacherId)
                .last("LIMIT 1"));
        if (chapter == null) {
            throw new BusinessException("章节不存在或不属于当前教师");
        }
        return chapter;
    }

    private Assignment requireOwnedAssignment(Long teacherId, Long assignmentId) {
        Assignment assignment = assignmentMapper.selectOne(new LambdaQueryWrapper<Assignment>()
                .eq(Assignment::getId, assignmentId)
                .eq(Assignment::getTeacherId, teacherId)
                .last("LIMIT 1"));
        if (assignment == null) {
            throw new BusinessException("作业不存在或无权限操作");
        }
        return assignment;
    }

    private AssignmentSubmit requireOwnedSubmission(Long teacherId, Long submissionId) {
        AssignmentSubmit submission = assignmentSubmitMapper.selectById(submissionId);
        if (submission == null) {
            throw new BusinessException("作业提交记录不存在");
        }
        requireOwnedAssignment(teacherId, submission.getAssignmentId());
        return submission;
    }

    private List<String> parseImageUrls(String imageUrlsJson) {
        if (!StringUtils.hasText(imageUrlsJson)) {
            return List.of();
        }
        try {
            List<String> imageUrls = objectMapper.readValue(imageUrlsJson, new TypeReference<List<String>>() {
            });
            List<String> normalizedUrls = new ArrayList<>();
            for (String imageUrl : imageUrls) {
                if (StringUtils.hasText(imageUrl)) {
                    normalizedUrls.add(imageUrl.trim());
                }
            }
            return normalizedUrls;
        } catch (Exception ex) {
            return List.of();
        }
    }

    private Map<Long, ClassInfo> loadClassMap(List<Assignment> assignments) {
        Set<Long> classIds = assignments.stream().map(Assignment::getClassId).collect(Collectors.toSet());
        return classInfoMapper.selectBatchIds(classIds).stream()
                .collect(Collectors.toMap(ClassInfo::getId, Function.identity()));
    }

    private Map<Long, Chapter> loadChapterMap(List<Assignment> assignments) {
        Set<Long> chapterIds = assignments.stream().map(Assignment::getChapterId).collect(Collectors.toSet());
        return chapterMapper.selectBatchIds(chapterIds).stream()
                .collect(Collectors.toMap(Chapter::getId, Function.identity()));
    }

    private Map<Long, SysUser> loadStudentMap(List<AssignmentSubmit> submissions) {
        Set<Long> studentIds = submissions.stream().map(AssignmentSubmit::getStudentId).collect(Collectors.toSet());
        return sysUserMapper.selectBatchIds(studentIds).stream()
                .collect(Collectors.toMap(SysUser::getId, Function.identity()));
    }

    private Long countSubmissions(Long assignmentId) {
        Long count = assignmentSubmitMapper.selectCount(new LambdaQueryWrapper<AssignmentSubmit>()
                .eq(AssignmentSubmit::getAssignmentId, assignmentId));
        return count == null ? 0L : count;
    }

    private String buildStudentName(SysUser student) {
        if (student == null) {
            return null;
        }
        if (StringUtils.hasText(student.getRealName())) {
            return student.getRealName();
        }
        return student.getUsername();
    }

    private TeacherAssignmentVO toAssignmentVO(Assignment assignment, ClassInfo classInfo, Chapter chapter, Long submissionCount) {
        return new TeacherAssignmentVO(
                assignment.getId(),
                assignment.getClassId(),
                classInfo == null ? null : classInfo.getClassName(),
                assignment.getChapterId(),
                chapter == null ? null : chapter.getTitle(),
                assignment.getTeacherId(),
                assignment.getTitle(),
                assignment.getContent(),
                assignment.getStartTime(),
                assignment.getEndTime(),
                assignment.getStatus(),
                assignment.getCreateTime(),
                submissionCount
        );
    }
}
