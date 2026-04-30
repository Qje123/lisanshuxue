package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.StudentAssignmentSubmitRequest;
import com.xxx.discretelearning.entity.Assignment;
import com.xxx.discretelearning.entity.AssignmentSubmit;
import com.xxx.discretelearning.entity.Chapter;
import com.xxx.discretelearning.entity.ClassInfo;
import com.xxx.discretelearning.entity.ClassMember;
import com.xxx.discretelearning.mapper.AssignmentMapper;
import com.xxx.discretelearning.mapper.AssignmentSubmitMapper;
import com.xxx.discretelearning.mapper.ChapterMapper;
import com.xxx.discretelearning.mapper.ClassInfoMapper;
import com.xxx.discretelearning.mapper.ClassMemberMapper;
import com.xxx.discretelearning.service.StudentAssignmentService;
import com.xxx.discretelearning.vo.StudentAssignmentSubmissionVO;
import com.xxx.discretelearning.vo.StudentAssignmentVO;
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
public class StudentAssignmentServiceImpl implements StudentAssignmentService {

    private static final String ASSIGNMENT_STATUS_PUBLISHED = "PUBLISHED";
    private static final String SUBMISSION_STATUS_SUBMITTED = "SUBMITTED";
    private static final String SUBMISSION_STATUS_GRADED = "GRADED";
    private static final String SUBMISSION_STATUS_TEXT_UNSUBMITTED = "未提交";
    private static final String SUBMISSION_STATUS_TEXT_SUBMITTED = "已提交";
    private static final String SUBMISSION_STATUS_TEXT_GRADED = "已批改";
    private static final int MAX_IMAGE_COUNT = 3;

    private final AssignmentMapper assignmentMapper;
    private final AssignmentSubmitMapper assignmentSubmitMapper;
    private final ClassMemberMapper classMemberMapper;
    private final ClassInfoMapper classInfoMapper;
    private final ChapterMapper chapterMapper;
    private final ObjectMapper objectMapper;

    public StudentAssignmentServiceImpl(AssignmentMapper assignmentMapper,
                                        AssignmentSubmitMapper assignmentSubmitMapper,
                                        ClassMemberMapper classMemberMapper,
                                        ClassInfoMapper classInfoMapper,
                                        ChapterMapper chapterMapper,
                                        ObjectMapper objectMapper) {
        this.assignmentMapper = assignmentMapper;
        this.assignmentSubmitMapper = assignmentSubmitMapper;
        this.classMemberMapper = classMemberMapper;
        this.classInfoMapper = classInfoMapper;
        this.chapterMapper = chapterMapper;
        this.objectMapper = objectMapper;
    }

    @Override
    public List<StudentAssignmentVO> list(Long studentId) {
        Set<Long> classIds = loadStudentClassIds(studentId);
        if (classIds.isEmpty()) {
            return List.of();
        }

        List<Assignment> assignments = assignmentMapper.selectList(new LambdaQueryWrapper<Assignment>()
                .in(Assignment::getClassId, classIds)
                .eq(Assignment::getStatus, ASSIGNMENT_STATUS_PUBLISHED)
                .orderByDesc(Assignment::getCreateTime));
        if (assignments.isEmpty()) {
            return List.of();
        }

        Map<Long, ClassInfo> classMap = loadClassMap(assignments);
        Map<Long, Chapter> chapterMap = loadChapterMap(assignments);
        Map<Long, AssignmentSubmit> submissionMap = loadSubmissionMap(studentId, assignments);

        return assignments.stream().map(assignment -> toAssignmentVO(
                assignment,
                classMap.get(assignment.getClassId()),
                chapterMap.get(assignment.getChapterId()),
                submissionMap.get(assignment.getId())
        )).toList();
    }

    @Override
    public StudentAssignmentVO getById(Long studentId, Long assignmentId) {
        Assignment assignment = requireStudentVisibleAssignment(studentId, assignmentId);
        ClassInfo classInfo = classInfoMapper.selectById(assignment.getClassId());
        Chapter chapter = chapterMapper.selectById(assignment.getChapterId());
        AssignmentSubmit submission = assignmentSubmitMapper.selectOne(new LambdaQueryWrapper<AssignmentSubmit>()
                .eq(AssignmentSubmit::getAssignmentId, assignmentId)
                .eq(AssignmentSubmit::getStudentId, studentId)
                .last("LIMIT 1"));
        return toAssignmentVO(assignment, classInfo, chapter, submission);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void submit(Long studentId, Long assignmentId, StudentAssignmentSubmitRequest request) {
        Assignment assignment = requireStudentVisibleAssignment(studentId, assignmentId);
        validateSubmissionRequest(assignment, request);
        AssignmentSubmit submission = assignmentSubmitMapper.selectOne(new LambdaQueryWrapper<AssignmentSubmit>()
                .eq(AssignmentSubmit::getAssignmentId, assignmentId)
                .eq(AssignmentSubmit::getStudentId, studentId)
                .last("LIMIT 1"));
        String normalizedAnswerContent = normalizeAnswerContent(request.getAnswerContent());
        String imageUrlsJson = stringifyImageUrls(request.getImageUrls());
        if (submission == null) {
            submission = new AssignmentSubmit();
            submission.setAssignmentId(assignmentId);
            submission.setStudentId(studentId);
            submission.setAnswerContent(normalizedAnswerContent);
            submission.setImageUrls(imageUrlsJson);
            submission.setSubmitTime(LocalDateTime.now());
            submission.setStatus(SUBMISSION_STATUS_SUBMITTED);
            assignmentSubmitMapper.insert(submission);
            return;
        }

        if (SUBMISSION_STATUS_GRADED.equals(submission.getStatus())) {
            throw new BusinessException("该作业已批改，当前不允许重新提交");
        }

        submission.setAnswerContent(normalizedAnswerContent);
        submission.setImageUrls(imageUrlsJson);
        submission.setSubmitTime(LocalDateTime.now());
        submission.setStatus(SUBMISSION_STATUS_SUBMITTED);
        assignmentSubmitMapper.updateById(submission);
    }

    @Override
    public StudentAssignmentSubmissionVO mySubmission(Long studentId, Long assignmentId) {
        requireStudentVisibleAssignment(studentId, assignmentId);
        AssignmentSubmit submission = assignmentSubmitMapper.selectOne(new LambdaQueryWrapper<AssignmentSubmit>()
                .eq(AssignmentSubmit::getAssignmentId, assignmentId)
                .eq(AssignmentSubmit::getStudentId, studentId)
                .last("LIMIT 1"));
        if (submission == null) {
            throw new BusinessException("你还没有提交该作业");
        }
        return new StudentAssignmentSubmissionVO(
                submission.getId(),
                submission.getAssignmentId(),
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

    private Assignment requireStudentVisibleAssignment(Long studentId, Long assignmentId) {
        Assignment assignment = assignmentMapper.selectById(assignmentId);
        if (assignment == null || !ASSIGNMENT_STATUS_PUBLISHED.equals(assignment.getStatus())) {
            throw new BusinessException("作业不存在");
        }
        Long count = classMemberMapper.selectCount(new LambdaQueryWrapper<ClassMember>()
                .eq(ClassMember::getStudentId, studentId)
                .eq(ClassMember::getClassId, assignment.getClassId()));
        if (count == null || count == 0) {
            throw new BusinessException("无权限查看该作业");
        }
        return assignment;
    }

    private void validateSubmissionRequest(Assignment assignment, StudentAssignmentSubmitRequest request) {
        if (assignment.getEndTime() != null && LocalDateTime.now().isAfter(assignment.getEndTime())) {
            throw new BusinessException("该作业已截止，当前不可提交");
        }
        String answerContent = normalizeAnswerContent(request == null ? null : request.getAnswerContent());
        List<String> imageUrls = normalizeImageUrls(request == null ? null : request.getImageUrls());
        if (!StringUtils.hasText(answerContent) && imageUrls.isEmpty()) {
            throw new BusinessException("请至少填写作答内容或上传1张图片");
        }
        if (imageUrls.size() > MAX_IMAGE_COUNT) {
            throw new BusinessException("最多只能上传3张图片");
        }
    }

    private Set<Long> loadStudentClassIds(Long studentId) {
        return classMemberMapper.selectList(new LambdaQueryWrapper<ClassMember>()
                        .eq(ClassMember::getStudentId, studentId))
                .stream()
                .map(ClassMember::getClassId)
                .collect(Collectors.toSet());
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

    private Map<Long, AssignmentSubmit> loadSubmissionMap(Long studentId, List<Assignment> assignments) {
        Set<Long> assignmentIds = assignments.stream().map(Assignment::getId).collect(Collectors.toSet());
        return assignmentSubmitMapper.selectList(new LambdaQueryWrapper<AssignmentSubmit>()
                        .eq(AssignmentSubmit::getStudentId, studentId)
                        .in(AssignmentSubmit::getAssignmentId, assignmentIds))
                .stream()
                .collect(Collectors.toMap(AssignmentSubmit::getAssignmentId, Function.identity()));
    }

    private StudentAssignmentVO toAssignmentVO(Assignment assignment,
                                               ClassInfo classInfo,
                                               Chapter chapter,
                                               AssignmentSubmit submission) {
        return new StudentAssignmentVO(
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
                submission != null,
                submission == null ? null : submission.getStatus(),
                resolveSubmissionStatusText(submission)
        );
    }

    private String resolveSubmissionStatusText(AssignmentSubmit submission) {
        if (submission == null || !StringUtils.hasText(submission.getStatus())) {
            return SUBMISSION_STATUS_TEXT_UNSUBMITTED;
        }
        if (SUBMISSION_STATUS_GRADED.equals(submission.getStatus())) {
            return SUBMISSION_STATUS_TEXT_GRADED;
        }
        return SUBMISSION_STATUS_TEXT_SUBMITTED;
    }

    private String normalizeAnswerContent(String answerContent) {
        return StringUtils.hasText(answerContent) ? answerContent.trim() : "";
    }

    private List<String> normalizeImageUrls(List<String> imageUrls) {
        if (imageUrls == null || imageUrls.isEmpty()) {
            return List.of();
        }
        List<String> normalizedUrls = new ArrayList<>();
        for (String imageUrl : imageUrls) {
            if (StringUtils.hasText(imageUrl)) {
                normalizedUrls.add(imageUrl.trim());
            }
        }
        return normalizedUrls;
    }

    private String stringifyImageUrls(List<String> imageUrls) {
        try {
            return objectMapper.writeValueAsString(normalizeImageUrls(imageUrls));
        } catch (Exception ex) {
            throw new BusinessException("保存图片信息失败，请稍后重试");
        }
    }

    private List<String> parseImageUrls(String imageUrlsJson) {
        if (!StringUtils.hasText(imageUrlsJson)) {
            return List.of();
        }
        try {
            List<String> imageUrls = objectMapper.readValue(imageUrlsJson, new TypeReference<List<String>>() {
            });
            return normalizeImageUrls(imageUrls);
        } catch (Exception ex) {
            return List.of();
        }
    }
}
