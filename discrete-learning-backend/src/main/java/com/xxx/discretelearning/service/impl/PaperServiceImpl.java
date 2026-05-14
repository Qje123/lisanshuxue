package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.TeacherPaperCreateRequest;
import com.xxx.discretelearning.dto.TeacherPaperQuestionsSaveRequest;
import com.xxx.discretelearning.dto.TeacherPaperUpdateRequest;
import com.xxx.discretelearning.entity.ClassInfo;
import com.xxx.discretelearning.entity.ExamRecord;
import com.xxx.discretelearning.entity.Paper;
import com.xxx.discretelearning.entity.PaperQuestion;
import com.xxx.discretelearning.entity.Question;
import com.xxx.discretelearning.mapper.ClassInfoMapper;
import com.xxx.discretelearning.mapper.ExamRecordMapper;
import com.xxx.discretelearning.mapper.PaperMapper;
import com.xxx.discretelearning.mapper.PaperQuestionMapper;
import com.xxx.discretelearning.mapper.QuestionMapper;
import com.xxx.discretelearning.service.PaperService;
import com.xxx.discretelearning.vo.PaperDetailVO;
import com.xxx.discretelearning.vo.PaperQuestionVO;
import com.xxx.discretelearning.vo.PaperVO;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class PaperServiceImpl implements PaperService {

    private static final String PAPER_STATUS_DRAFT = "DRAFT";
    private static final String PAPER_STATUS_PUBLISHED = "PUBLISHED";
    private static final String PAPER_STATUS_CANCELLED = "CANCELLED";
    private static final Set<String> PAPER_TYPE_QUESTION_ALLOWED = Set.of("SINGLE", "JUDGE", "BLANK", "SUBJECTIVE");
    private static final int MIN_DURATION_MINUTES = 10;
    private static final int MAX_DURATION_MINUTES = 180;

    private final PaperMapper paperMapper;
    private final PaperQuestionMapper paperQuestionMapper;
    private final QuestionMapper questionMapper;
    private final ClassInfoMapper classInfoMapper;
    private final ExamRecordMapper examRecordMapper;

    public PaperServiceImpl(PaperMapper paperMapper,
                            PaperQuestionMapper paperQuestionMapper,
                            QuestionMapper questionMapper,
                            ClassInfoMapper classInfoMapper,
                            ExamRecordMapper examRecordMapper) {
        this.paperMapper = paperMapper;
        this.paperQuestionMapper = paperQuestionMapper;
        this.questionMapper = questionMapper;
        this.classInfoMapper = classInfoMapper;
        this.examRecordMapper = examRecordMapper;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public List<PaperVO> create(Long teacherId, TeacherPaperCreateRequest request) {
        List<Long> classIds = normalizeCreateClassIds(request.getClassId(), request.getClassIds());
        String normalizedTitle = normalizePaperTitle(request.getTitle());
        Integer normalizedDurationMinutes = normalizeDurationMinutes(request.getDurationMinutes());
        requireCreateTimeFields(request.getStartTime(), request.getEndTime());
        validateTimeRange(request.getStartTime(), request.getEndTime());
        List<PaperVO> result = new ArrayList<>();
        for (Long classId : classIds) {
            ClassInfo classInfo = requireOwnedClass(teacherId, classId);
            Paper paper = new Paper();
            paper.setClassId(classId);
            paper.setTeacherId(teacherId);
            paper.setTitle(normalizedTitle);
            paper.setDurationMinutes(normalizedDurationMinutes);
            paper.setTotalScore(BigDecimal.ZERO);
            paper.setStatus(PAPER_STATUS_DRAFT);
            paper.setStartTime(request.getStartTime());
            paper.setEndTime(request.getEndTime());
            paper.setCreateTime(LocalDateTime.now());
            paperMapper.insert(paper);
            result.add(toPaperVO(paper, classInfo, 0, false));
        }
        return result;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void update(Long teacherId, Long paperId, TeacherPaperUpdateRequest request) {
        validateTimeRange(request.getStartTime(), request.getEndTime());
        Paper paper = requireOwnedPaper(teacherId, paperId);
        requireDraftPaper(paper, "已发布试卷不允许修改");
        requireOwnedClass(teacherId, request.getClassId());

        paper.setClassId(request.getClassId());
        paper.setTitle(request.getTitle().trim());
        paper.setDurationMinutes(normalizeDurationMinutes(request.getDurationMinutes()));
        paper.setStartTime(request.getStartTime());
        paper.setEndTime(request.getEndTime());
        paperMapper.updateById(paper);
    }

    @Override
    public List<PaperVO> list(Long teacherId, Long classId, String status, String keyword) {
        LambdaQueryWrapper<Paper> wrapper = new LambdaQueryWrapper<Paper>()
                .eq(Paper::getTeacherId, teacherId)
                .orderByDesc(Paper::getCreateTime);
        if (classId != null) {
            requireOwnedClass(teacherId, classId);
            wrapper.eq(Paper::getClassId, classId);
        }
        if (StringUtils.hasText(status)) {
            wrapper.eq(Paper::getStatus, normalizePaperStatus(status));
        }
        if (StringUtils.hasText(keyword)) {
            wrapper.like(Paper::getTitle, keyword);
        }

        List<Paper> papers = paperMapper.selectList(wrapper);
        if (papers.isEmpty()) {
            return List.of();
        }
        Map<Long, ClassInfo> classMap = loadClassMap(papers);
        Map<Long, Integer> questionCountMap = loadQuestionCountMap(papers);
        Set<Long> paperIdsWithExamRecord = loadPaperIdsWithExamRecord(papers);
        return papers.stream()
                .map(paper -> toPaperVO(
                        paper,
                        classMap.get(paper.getClassId()),
                        questionCountMap.getOrDefault(paper.getId(), 0),
                        paperIdsWithExamRecord.contains(paper.getId())
                ))
                .toList();
    }

    @Override
    public PaperDetailVO getById(Long teacherId, Long paperId) {
        Paper paper = requireOwnedPaper(teacherId, paperId);
        ClassInfo classInfo = classInfoMapper.selectById(paper.getClassId());
        return new PaperDetailVO(
                paper.getId(),
                paper.getClassId(),
                classInfo == null ? null : classInfo.getClassName(),
                paper.getTeacherId(),
                paper.getTitle(),
                paper.getDurationMinutes(),
                paper.getTotalScore(),
                paper.getStatus(),
                paper.getStartTime(),
                paper.getEndTime(),
                paper.getCreateTime(),
                hasExamRecord(paperId),
                listQuestions(teacherId, paperId)
        );
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void delete(Long teacherId, Long paperId) {
        Paper paper = requireOwnedPaper(teacherId, paperId);
        if (hasExamRecord(paperId)) {
            throw new BusinessException("该试卷已有学生作答记录，不允许删除");
        }
        paperQuestionMapper.delete(new LambdaQueryWrapper<PaperQuestion>()
                .eq(PaperQuestion::getPaperId, paperId));
        paperMapper.deleteById(paperId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void saveQuestions(Long teacherId, Long paperId, TeacherPaperQuestionsSaveRequest request) {
        Paper paper = requireOwnedPaper(teacherId, paperId);
        requireDraftPaper(paper, "已发布试卷不允许修改题目");
        Set<Long> uniqueQuestionIds = request.getQuestionIds().stream()
                .filter(Objects::nonNull)
                .collect(Collectors.toCollection(LinkedHashSet::new));

        List<Question> questions = uniqueQuestionIds.isEmpty()
                ? List.of()
                : loadOwnedQuestions(teacherId, uniqueQuestionIds);

        paperQuestionMapper.delete(new LambdaQueryWrapper<PaperQuestion>()
                .eq(PaperQuestion::getPaperId, paperId));

        Map<Long, Question> questionMap = questions.stream()
                .collect(Collectors.toMap(Question::getId, Function.identity()));
        List<Long> sortedQuestionIds = uniqueQuestionIds.stream()
                .sorted((leftId, rightId) -> {
                    Question left = questionMap.get(leftId);
                    Question right = questionMap.get(rightId);
                    int typeCompare = Integer.compare(questionTypeOrder(left), questionTypeOrder(right));
                    if (typeCompare != 0) {
                        return typeCompare;
                    }
                    return Integer.compare(insertionOrder(uniqueQuestionIds, leftId), insertionOrder(uniqueQuestionIds, rightId));
                })
                .toList();

        int sortNo = 1;
        for (Long questionId : sortedQuestionIds) {
            PaperQuestion paperQuestion = new PaperQuestion();
            paperQuestion.setPaperId(paperId);
            paperQuestion.setQuestionId(questionId);
            paperQuestion.setSortNo(sortNo++);
            paperQuestionMapper.insert(paperQuestion);
        }

        paper.setTotalScore(calculateTotalScore(questions));
        paperMapper.updateById(paper);
    }

    @Override
    public List<PaperQuestionVO> listQuestions(Long teacherId, Long paperId) {
        requireOwnedPaper(teacherId, paperId);
        List<PaperQuestion> paperQuestions = paperQuestionMapper.selectList(new LambdaQueryWrapper<PaperQuestion>()
                .eq(PaperQuestion::getPaperId, paperId)
                .orderByAsc(PaperQuestion::getSortNo)
                .orderByAsc(PaperQuestion::getId));
        if (paperQuestions.isEmpty()) {
            return List.of();
        }
        Set<Long> questionIds = paperQuestions.stream().map(PaperQuestion::getQuestionId).collect(Collectors.toSet());
        Map<Long, Question> questionMap = questionMapper.selectBatchIds(questionIds).stream()
                .filter(question -> Objects.equals(question.getTeacherId(), teacherId))
                .collect(Collectors.toMap(Question::getId, Function.identity()));

        List<PaperQuestionVO> result = new ArrayList<>();
        int displaySortNo = 1;
        for (PaperQuestion paperQuestion : sortPaperQuestionsByType(paperQuestions, questionMap)) {
            Question question = questionMap.get(paperQuestion.getQuestionId());
            if (question != null) {
                result.add(toPaperQuestionVO(paperQuestion, question, displaySortNo++));
            }
        }
        return result;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int syncQuestionsToBatch(Long teacherId, Long paperId) {
        Paper currentPaper = requireOwnedPaper(teacherId, paperId);
        requireDraftPaper(currentPaper, "只有草稿试卷才可同步题目");
        List<PaperQuestion> sourceQuestions = loadSourcePaperQuestions(teacherId, paperId);
        List<Paper> siblingPapers = loadBatchSiblingDraftPapers(currentPaper);
        copyQuestionsToPapers(siblingPapers, sourceQuestions, currentPaper.getTotalScore());
        return siblingPapers.size();
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int syncQuestionsAndPublishBatch(Long teacherId, Long paperId) {
        Paper currentPaper = requireOwnedPaper(teacherId, paperId);
        requireDraftPaper(currentPaper, "只有草稿试卷才可批量发布");
        validateTimeRange(currentPaper.getStartTime(), currentPaper.getEndTime());
        List<PaperQuestion> sourceQuestions = loadSourcePaperQuestions(teacherId, paperId);
        BigDecimal totalScore = calculateTotalScore(loadQuestionsByPaperQuestions(teacherId, sourceQuestions));
        if (totalScore.compareTo(BigDecimal.ZERO) <= 0) {
            throw new BusinessException("试卷总分必须大于0，不能发布");
        }

        List<Paper> siblingPapers = loadBatchSiblingDraftPapers(currentPaper);
        copyQuestionsToPapers(siblingPapers, sourceQuestions, totalScore);

        currentPaper.setTotalScore(totalScore);
        currentPaper.setStatus(PAPER_STATUS_PUBLISHED);
        paperMapper.updateById(currentPaper);

        for (Paper siblingPaper : siblingPapers) {
            validateTimeRange(siblingPaper.getStartTime(), siblingPaper.getEndTime());
            siblingPaper.setTotalScore(totalScore);
            siblingPaper.setStatus(PAPER_STATUS_PUBLISHED);
            paperMapper.updateById(siblingPaper);
        }
        return siblingPapers.size() + 1;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void publish(Long teacherId, Long paperId) {
        Paper paper = requireOwnedPaper(teacherId, paperId);
        requireDraftPaper(paper, "试卷当前状态不允许发布");
        validateTimeRange(paper.getStartTime(), paper.getEndTime());
        List<PaperQuestionVO> questions = listQuestions(teacherId, paperId);
        if (questions.isEmpty()) {
            throw new BusinessException("试卷尚未选择题目，不能发布");
        }
        BigDecimal totalScore = questions.stream()
                .map(PaperQuestionVO::getScore)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        if (totalScore.compareTo(BigDecimal.ZERO) <= 0) {
            throw new BusinessException("试卷总分必须大于0，不能发布");
        }
        paper.setTotalScore(totalScore);
        paper.setStatus(PAPER_STATUS_PUBLISHED);
        paperMapper.updateById(paper);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void withdraw(Long teacherId, Long paperId) {
        Paper paper = requireOwnedPaper(teacherId, paperId);
        requirePublishedPaper(paper, "只有已发布试卷才可撤回");
        if (hasExamRecord(paperId)) {
            throw new BusinessException("该试卷已有学生提交，不允许撤回");
        }
        paper.setStatus(PAPER_STATUS_DRAFT);
        paperMapper.updateById(paper);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void cancel(Long teacherId, Long paperId) {
        Paper paper = requireOwnedPaper(teacherId, paperId);
        requirePublishedPaper(paper, "只有已发布试卷才可作废");
        if (!hasExamRecord(paperId)) {
            throw new BusinessException("该试卷尚无学生作答记录，请直接删除");
        }
        paper.setStatus(PAPER_STATUS_CANCELLED);
        paperMapper.updateById(paper);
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

    private Paper requireOwnedPaper(Long teacherId, Long paperId) {
        Paper paper = paperMapper.selectOne(new LambdaQueryWrapper<Paper>()
                .eq(Paper::getId, paperId)
                .eq(Paper::getTeacherId, teacherId)
                .last("LIMIT 1"));
        if (paper == null) {
            throw new BusinessException("试卷不存在或无权限操作");
        }
        return paper;
    }

    private List<Question> loadOwnedQuestions(Long teacherId, Set<Long> questionIds) {
        List<Question> questions = questionMapper.selectBatchIds(questionIds);
        if (questions.size() != questionIds.size()) {
            throw new BusinessException("存在题目不存在");
        }
        boolean hasInvalidQuestion = questions.stream().anyMatch(question -> !Objects.equals(question.getTeacherId(), teacherId));
        if (hasInvalidQuestion) {
            throw new BusinessException("只能选择当前教师自己的题目");
        }
        boolean hasInvalidQuestionType = questions.stream()
                .map(Question::getQuestionType)
                .anyMatch(questionType -> !PAPER_TYPE_QUESTION_ALLOWED.contains(questionType));
        if (hasInvalidQuestionType) {
            throw new BusinessException("试卷只允许选择SINGLE、JUDGE、BLANK或SUBJECTIVE题目");
        }
        return questions;
    }

    private void requireDraftPaper(Paper paper, String message) {
        if (!PAPER_STATUS_DRAFT.equals(paper.getStatus())) {
            throw new BusinessException(message);
        }
    }

    private void requirePublishedPaper(Paper paper, String message) {
        if (!PAPER_STATUS_PUBLISHED.equals(paper.getStatus())) {
            throw new BusinessException(message);
        }
    }

    private boolean hasExamRecord(Long paperId) {
        return examRecordMapper.selectCount(new LambdaQueryWrapper<ExamRecord>()
                .eq(ExamRecord::getPaperId, paperId)) > 0;
    }

    private List<PaperQuestion> loadSourcePaperQuestions(Long teacherId, Long paperId) {
        List<PaperQuestion> sourceQuestions = paperQuestionMapper.selectList(new LambdaQueryWrapper<PaperQuestion>()
                .eq(PaperQuestion::getPaperId, paperId)
                .orderByAsc(PaperQuestion::getSortNo)
                .orderByAsc(PaperQuestion::getId));
        if (sourceQuestions.isEmpty()) {
            throw new BusinessException("请先完成当前试卷组卷，再执行同步");
        }
        Map<Long, Question> questionMap = loadQuestionsByPaperQuestions(teacherId, sourceQuestions).stream()
                .collect(Collectors.toMap(Question::getId, Function.identity()));
        return renumberPaperQuestions(sortPaperQuestionsByType(sourceQuestions, questionMap));
    }

    private List<Paper> loadBatchSiblingDraftPapers(Paper currentPaper) {
        return paperMapper.selectList(new LambdaQueryWrapper<Paper>()
                .eq(Paper::getTeacherId, currentPaper.getTeacherId())
                .eq(Paper::getTitle, currentPaper.getTitle())
                .eq(Paper::getDurationMinutes, currentPaper.getDurationMinutes())
                .eq(Paper::getStartTime, currentPaper.getStartTime())
                .eq(Paper::getEndTime, currentPaper.getEndTime())
                .eq(Paper::getStatus, PAPER_STATUS_DRAFT)
                .ne(Paper::getId, currentPaper.getId())
                .orderByAsc(Paper::getCreateTime)
                .orderByAsc(Paper::getId));
    }

    private List<Question> loadQuestionsByPaperQuestions(Long teacherId, List<PaperQuestion> paperQuestions) {
        Set<Long> questionIds = paperQuestions.stream()
                .map(PaperQuestion::getQuestionId)
                .collect(Collectors.toCollection(LinkedHashSet::new));
        return questionIds.isEmpty() ? List.of() : loadOwnedQuestions(teacherId, questionIds);
    }

    private void copyQuestionsToPapers(List<Paper> targetPapers, List<PaperQuestion> sourceQuestions, BigDecimal totalScore) {
        for (Paper targetPaper : targetPapers) {
            paperQuestionMapper.delete(new LambdaQueryWrapper<PaperQuestion>()
                    .eq(PaperQuestion::getPaperId, targetPaper.getId()));
            int sortNo = 1;
            for (PaperQuestion sourceQuestion : sourceQuestions) {
                PaperQuestion copiedQuestion = new PaperQuestion();
                copiedQuestion.setPaperId(targetPaper.getId());
                copiedQuestion.setQuestionId(sourceQuestion.getQuestionId());
                copiedQuestion.setSortNo(sortNo++);
                paperQuestionMapper.insert(copiedQuestion);
            }
            targetPaper.setTotalScore(totalScore);
            paperMapper.updateById(targetPaper);
        }
    }

    private void validateTimeRange(LocalDateTime startTime, LocalDateTime endTime) {
        if (!endTime.isAfter(startTime)) {
            throw new BusinessException("截止时间必须晚于开始时间");
        }
    }

    private void requireCreateTimeFields(LocalDateTime startTime, LocalDateTime endTime) {
        if (startTime == null || endTime == null) {
            throw new BusinessException("开始时间和截止时间不能为空");
        }
    }

    private Integer normalizeDurationMinutes(Integer durationMinutes) {
        if (durationMinutes == null) {
            throw new BusinessException("考试时长不能为空");
        }
        if (durationMinutes < MIN_DURATION_MINUTES || durationMinutes > MAX_DURATION_MINUTES) {
            throw new BusinessException("考试时长必须在10到180分钟之间");
        }
        return durationMinutes;
    }

    private String normalizePaperTitle(String title) {
        if (!StringUtils.hasText(title)) {
            throw new BusinessException("试卷标题不能为空");
        }
        return title.trim();
    }

    private List<Long> normalizeCreateClassIds(Long classId, List<Long> classIds) {
        List<Long> sourceClassIds = classIds;
        if ((sourceClassIds == null || sourceClassIds.isEmpty()) && classId != null) {
            sourceClassIds = List.of(classId);
        }
        if (sourceClassIds == null || sourceClassIds.isEmpty()) {
            throw new BusinessException("至少选择一个班级");
        }
        List<Long> normalizedClassIds = sourceClassIds.stream()
                .filter(Objects::nonNull)
                .distinct()
                .toList();
        if (normalizedClassIds.isEmpty()) {
            throw new BusinessException("至少选择一个班级");
        }
        return normalizedClassIds;
    }

    private String normalizePaperStatus(String status) {
        String normalized = status == null ? "" : status.trim().toUpperCase();
        if (PAPER_STATUS_DRAFT.equals(normalized)
                || PAPER_STATUS_PUBLISHED.equals(normalized)
                || PAPER_STATUS_CANCELLED.equals(normalized)) {
            return normalized;
        }
        throw new BusinessException("试卷状态只允许为DRAFT、PUBLISHED或CANCELLED");
    }

    private BigDecimal calculateTotalScore(List<Question> questions) {
        return questions.stream()
                .map(Question::getScore)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
    }

    private int questionTypeOrder(Question question) {
        if (question == null || question.getQuestionType() == null) {
            return 99;
        }
        return switch (question.getQuestionType()) {
            case "SINGLE" -> 1;
            case "JUDGE" -> 2;
            case "BLANK" -> 3;
            case "SUBJECTIVE" -> 4;
            default -> 99;
        };
    }

    private int insertionOrder(Set<Long> questionIds, Long questionId) {
        int index = 0;
        for (Long currentId : questionIds) {
            if (Objects.equals(currentId, questionId)) {
                return index;
            }
            index++;
        }
        return Integer.MAX_VALUE;
    }

    private List<PaperQuestion> sortPaperQuestionsByType(List<PaperQuestion> paperQuestions, Map<Long, Question> questionMap) {
        return paperQuestions.stream()
                .sorted((left, right) -> {
                    int typeCompare = Integer.compare(
                            questionTypeOrder(questionMap.get(left.getQuestionId())),
                            questionTypeOrder(questionMap.get(right.getQuestionId())));
                    if (typeCompare != 0) {
                        return typeCompare;
                    }
                    int sortCompare = Integer.compare(
                            left.getSortNo() == null ? Integer.MAX_VALUE : left.getSortNo(),
                            right.getSortNo() == null ? Integer.MAX_VALUE : right.getSortNo());
                    if (sortCompare != 0) {
                        return sortCompare;
                    }
                    return Long.compare(
                            left.getId() == null ? Long.MAX_VALUE : left.getId(),
                            right.getId() == null ? Long.MAX_VALUE : right.getId());
                })
                .toList();
    }

    private List<PaperQuestion> renumberPaperQuestions(List<PaperQuestion> paperQuestions) {
        int sortNo = 1;
        for (PaperQuestion paperQuestion : paperQuestions) {
            paperQuestion.setSortNo(sortNo++);
        }
        return paperQuestions;
    }

    private Map<Long, ClassInfo> loadClassMap(List<Paper> papers) {
        Set<Long> classIds = papers.stream().map(Paper::getClassId).collect(Collectors.toSet());
        return classInfoMapper.selectBatchIds(classIds).stream()
                .collect(Collectors.toMap(ClassInfo::getId, Function.identity()));
    }

    private Map<Long, Integer> loadQuestionCountMap(List<Paper> papers) {
        Set<Long> paperIds = papers.stream().map(Paper::getId).collect(Collectors.toSet());
        return paperQuestionMapper.selectList(new LambdaQueryWrapper<PaperQuestion>()
                        .in(PaperQuestion::getPaperId, paperIds))
                .stream()
                .collect(Collectors.groupingBy(PaperQuestion::getPaperId, Collectors.collectingAndThen(Collectors.counting(), Long::intValue)));
    }

    private Set<Long> loadPaperIdsWithExamRecord(List<Paper> papers) {
        Set<Long> paperIds = papers.stream().map(Paper::getId).collect(Collectors.toSet());
        if (paperIds.isEmpty()) {
            return Set.of();
        }
        return examRecordMapper.selectList(new LambdaQueryWrapper<ExamRecord>()
                        .select(ExamRecord::getPaperId)
                        .in(ExamRecord::getPaperId, paperIds))
                .stream()
                .map(ExamRecord::getPaperId)
                .collect(Collectors.toSet());
    }

    private PaperVO toPaperVO(Paper paper, ClassInfo classInfo, Integer questionCount, Boolean hasExamRecord) {
        return new PaperVO(
                paper.getId(),
                paper.getClassId(),
                classInfo == null ? null : classInfo.getClassName(),
                paper.getTeacherId(),
                paper.getTitle(),
                paper.getDurationMinutes(),
                paper.getTotalScore(),
                paper.getStatus(),
                paper.getStartTime(),
                paper.getEndTime(),
                paper.getCreateTime(),
                questionCount,
                hasExamRecord
        );
    }

    private PaperQuestionVO toPaperQuestionVO(PaperQuestion paperQuestion, Question question, Integer sortNo) {
        return new PaperQuestionVO(
                paperQuestion.getId(),
                sortNo,
                question.getId(),
                question.getChapterId(),
                question.getQuestionType(),
                question.getDifficulty(),
                question.getStem(),
                question.getOptionA(),
                question.getOptionB(),
                question.getOptionC(),
                question.getOptionD(),
                question.getCorrectAnswer(),
                question.getAnalysis(),
                question.getScore()
        );
    }
}
