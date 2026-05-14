package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.StudentExamAnswerRequest;
import com.xxx.discretelearning.dto.StudentExamSubmitRequest;
import com.xxx.discretelearning.entity.ClassInfo;
import com.xxx.discretelearning.entity.ExamAnswer;
import com.xxx.discretelearning.entity.ExamRecord;
import com.xxx.discretelearning.entity.Paper;
import com.xxx.discretelearning.entity.PaperQuestion;
import com.xxx.discretelearning.entity.Question;
import com.xxx.discretelearning.entity.SysUser;
import com.xxx.discretelearning.mapper.ClassInfoMapper;
import com.xxx.discretelearning.mapper.ExamAnswerMapper;
import com.xxx.discretelearning.mapper.ExamRecordMapper;
import com.xxx.discretelearning.mapper.PaperMapper;
import com.xxx.discretelearning.mapper.PaperQuestionMapper;
import com.xxx.discretelearning.mapper.QuestionMapper;
import com.xxx.discretelearning.mapper.SysUserMapper;
import com.xxx.discretelearning.service.StudentExamService;
import com.xxx.discretelearning.vo.StudentExamAnswerDetailVO;
import com.xxx.discretelearning.vo.StudentExamRecordDetailVO;
import com.xxx.discretelearning.vo.StudentExamRecordVO;
import com.xxx.discretelearning.vo.StudentExamSubmitVO;
import com.xxx.discretelearning.vo.StudentPaperDetailVO;
import com.xxx.discretelearning.vo.StudentPaperQuestionVO;
import com.xxx.discretelearning.vo.StudentPaperVO;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class StudentExamServiceImpl implements StudentExamService {

    private static final String PAPER_STATUS_PUBLISHED = "PUBLISHED";
    private static final String RECORD_STATUS_IN_PROGRESS = "IN_PROGRESS";
    private static final String RECORD_STATUS_SUBMITTED = "SUBMITTED";
    private static final String RECORD_STATUS_GRADED = "GRADED";
    private static final String QUESTION_TYPE_SINGLE = "SINGLE";
    private static final String QUESTION_TYPE_JUDGE = "JUDGE";
    private static final String QUESTION_TYPE_BLANK = "BLANK";
    private static final String QUESTION_TYPE_SUBJECTIVE = "SUBJECTIVE";
    private static final int MAX_SUBJECTIVE_IMAGE_COUNT = 3;

    private final PaperMapper paperMapper;
    private final PaperQuestionMapper paperQuestionMapper;
    private final QuestionMapper questionMapper;
    private final ClassInfoMapper classInfoMapper;
    private final ExamRecordMapper examRecordMapper;
    private final ExamAnswerMapper examAnswerMapper;
    private final SysUserMapper sysUserMapper;
    private final ObjectMapper objectMapper;

    public StudentExamServiceImpl(PaperMapper paperMapper,
                                  PaperQuestionMapper paperQuestionMapper,
                                  QuestionMapper questionMapper,
                                  ClassInfoMapper classInfoMapper,
                                  ExamRecordMapper examRecordMapper,
                                  ExamAnswerMapper examAnswerMapper,
                                  SysUserMapper sysUserMapper,
                                  ObjectMapper objectMapper) {
        this.paperMapper = paperMapper;
        this.paperQuestionMapper = paperQuestionMapper;
        this.questionMapper = questionMapper;
        this.classInfoMapper = classInfoMapper;
        this.examRecordMapper = examRecordMapper;
        this.examAnswerMapper = examAnswerMapper;
        this.sysUserMapper = sysUserMapper;
        this.objectMapper = objectMapper;
    }

    @Override
    public List<StudentPaperVO> listAvailablePapers(Long studentId) {
        Set<Long> classIds = loadStudentClassIds(studentId);
        if (classIds.isEmpty()) {
            return List.of();
        }

        List<Paper> papers = paperMapper.selectList(new LambdaQueryWrapper<Paper>()
                .in(Paper::getClassId, classIds)
                .eq(Paper::getStatus, PAPER_STATUS_PUBLISHED)
                .orderByAsc(Paper::getStartTime)
                .orderByDesc(Paper::getCreateTime));
        if (papers.isEmpty()) {
            return List.of();
        }

        Map<Long, ClassInfo> classMap = classInfoMapper.selectBatchIds(
                        papers.stream().map(Paper::getClassId).collect(Collectors.toSet()))
                .stream()
                .collect(Collectors.toMap(ClassInfo::getId, Function.identity()));
        Map<Long, ExamRecord> recordMap = loadRecordMap(studentId, papers);

        return papers.stream()
                .map(paper -> new StudentPaperVO(
                        paper.getId(),
                        paper.getClassId(),
                        classMap.get(paper.getClassId()) == null ? null : classMap.get(paper.getClassId()).getClassName(),
                        paper.getTitle(),
                        paper.getDurationMinutes(),
                        paper.getTotalScore(),
                        paper.getStartTime(),
                        paper.getEndTime(),
                        isSubmittedRecord(recordMap.get(paper.getId()))
                ))
                .toList();
    }

    @Override
    public StudentPaperDetailVO getPaperDetail(Long studentId, Long paperId) {
        Paper paper = requireVisiblePaper(studentId, paperId, true);
        ExamRecord activeRecord = getOrCreateActiveRecord(studentId, paper);
        List<StudentPaperQuestionVO> questions = loadPaperQuestionVOs(paperId);
        return new StudentPaperDetailVO(
                paper.getId(),
                paper.getTitle(),
                paper.getDurationMinutes(),
                paper.getTotalScore(),
                paper.getStartTime(),
                paper.getEndTime(),
                activeRecord.getDeadlineTime(),
                activeRecord.getStatus(),
                questions
        );
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public StudentExamSubmitVO submitExam(Long studentId, StudentExamSubmitRequest request) {
        Paper paper = requireVisiblePaper(studentId, request.getPaperId(), true);
        ExamRecord record = requireActiveRecord(studentId, paper);
        if (isSubmittedRecord(record)) {
            throw new BusinessException("该试卷已提交，不能重复考试");
        }
        LocalDateTime now = LocalDateTime.now();
        if (record.getDeadlineTime() != null && now.isAfter(record.getDeadlineTime())) {
            throw new BusinessException("答题时间已结束，请返回列表查看状态");
        }

        List<PaperQuestion> paperQuestions = paperQuestionMapper.selectList(new LambdaQueryWrapper<PaperQuestion>()
                .eq(PaperQuestion::getPaperId, request.getPaperId())
                .orderByAsc(PaperQuestion::getSortNo)
                .orderByAsc(PaperQuestion::getId));
        if (paperQuestions.isEmpty()) {
            throw new BusinessException("试卷暂无题目，不能提交");
        }

        Set<Long> questionIds = paperQuestions.stream().map(PaperQuestion::getQuestionId).collect(Collectors.toSet());
        Map<Long, Question> questionMap = questionMapper.selectBatchIds(questionIds).stream()
                .collect(Collectors.toMap(Question::getId, Function.identity()));
        if (questionMap.size() != questionIds.size()) {
            throw new BusinessException("试卷题目数据不完整");
        }
        paperQuestions = sortPaperQuestionsByType(paperQuestions, questionMap);

        Map<Long, SubmittedExamAnswer> submittedAnswerMap = buildSubmittedAnswerMap(request.getAnswers(), questionIds, questionMap);
        BigDecimal totalScore = BigDecimal.ZERO;
        boolean hasSubjectiveQuestion = false;
        List<ExamAnswer> answersToSave = new ArrayList<>();
        for (PaperQuestion paperQuestion : paperQuestions) {
            Question question = questionMap.get(paperQuestion.getQuestionId());
            SubmittedExamAnswer submittedAnswer = submittedAnswerMap.getOrDefault(question.getId(), SubmittedExamAnswer.empty());
            String studentAnswer = submittedAnswer.studentAnswer();
            boolean subjective = QUESTION_TYPE_SUBJECTIVE.equals(question.getQuestionType());
            hasSubjectiveQuestion = hasSubjectiveQuestion || subjective;
            boolean correct = isAnswerCorrect(question, studentAnswer);
            BigDecimal score = !subjective && correct ? question.getScore() : BigDecimal.ZERO;
            totalScore = totalScore.add(score);

            ExamAnswer examAnswer = new ExamAnswer();
            examAnswer.setQuestionId(question.getId());
            examAnswer.setStudentAnswer(studentAnswer);
            examAnswer.setImageUrls(toImageUrlsJson(submittedAnswer.imageUrls()));
            examAnswer.setIsCorrect(correct ? 1 : 0);
            examAnswer.setScore(score);
            answersToSave.add(examAnswer);
        }

        LocalDateTime submitTime = LocalDateTime.now();
        record.setTotalScore(totalScore);
        record.setSubmitTime(submitTime);
        record.setStatus(hasSubjectiveQuestion ? RECORD_STATUS_SUBMITTED : RECORD_STATUS_GRADED);
        examRecordMapper.updateById(record);

        for (ExamAnswer examAnswer : answersToSave) {
            examAnswer.setRecordId(record.getId());
            examAnswerMapper.insert(examAnswer);
        }

        return new StudentExamSubmitVO(record.getId(), paper.getId(), visibleScore(record), submitTime, record.getStatus());
    }

    @Override
    public List<StudentExamRecordVO> listMyRecords(Long studentId) {
        List<ExamRecord> records = examRecordMapper.selectList(new LambdaQueryWrapper<ExamRecord>()
                .eq(ExamRecord::getStudentId, studentId)
                .in(ExamRecord::getStatus, List.of(RECORD_STATUS_SUBMITTED, RECORD_STATUS_GRADED))
                .orderByDesc(ExamRecord::getSubmitTime)
                .orderByDesc(ExamRecord::getId));
        if (records.isEmpty()) {
            return List.of();
        }

        Map<Long, Paper> paperMap = paperMapper.selectBatchIds(records.stream().map(ExamRecord::getPaperId).collect(Collectors.toSet()))
                .stream()
                .collect(Collectors.toMap(Paper::getId, Function.identity()));

        return records.stream()
                .map(record -> {
                    Paper paper = paperMap.get(record.getPaperId());
                    return new StudentExamRecordVO(
                            record.getId(),
                            record.getPaperId(),
                            paper == null ? null : paper.getTitle(),
                            paper == null ? null : paper.getDurationMinutes(),
                            visibleScore(record),
                            paper == null ? null : paper.getTotalScore(),
                            record.getSubmitTime(),
                            record.getStatus()
                    );
                })
                .toList();
    }

    @Override
    public StudentExamRecordDetailVO getMyRecordDetail(Long studentId, Long recordId) {
        ExamRecord record = examRecordMapper.selectOne(new LambdaQueryWrapper<ExamRecord>()
                .eq(ExamRecord::getId, recordId)
                .eq(ExamRecord::getStudentId, studentId)
                .in(ExamRecord::getStatus, List.of(RECORD_STATUS_SUBMITTED, RECORD_STATUS_GRADED))
                .last("LIMIT 1"));
        if (record == null) {
            throw new BusinessException("考试记录不存在");
        }
        if (!RECORD_STATUS_GRADED.equals(record.getStatus())) {
            throw new BusinessException("试卷待批改完成后才能查看详情");
        }

        Paper paper = paperMapper.selectById(record.getPaperId());
        if (paper == null) {
            throw new BusinessException("试卷不存在");
        }

        Map<Long, ExamAnswer> answerMap = examAnswerMapper.selectList(new LambdaQueryWrapper<ExamAnswer>()
                        .eq(ExamAnswer::getRecordId, recordId))
                .stream()
                .collect(Collectors.toMap(ExamAnswer::getQuestionId, Function.identity()));

        List<PaperQuestion> paperQuestions = paperQuestionMapper.selectList(new LambdaQueryWrapper<PaperQuestion>()
                .eq(PaperQuestion::getPaperId, paper.getId())
                .orderByAsc(PaperQuestion::getSortNo)
                .orderByAsc(PaperQuestion::getId));
        Map<Long, Question> questionMap = questionMapper.selectBatchIds(
                        paperQuestions.stream().map(PaperQuestion::getQuestionId).collect(Collectors.toSet()))
                .stream()
                .collect(Collectors.toMap(Question::getId, Function.identity()));
        paperQuestions = sortPaperQuestionsByType(paperQuestions, questionMap);

        List<StudentExamAnswerDetailVO> details = new ArrayList<>();
        for (PaperQuestion paperQuestion : paperQuestions) {
            Question question = questionMap.get(paperQuestion.getQuestionId());
            ExamAnswer examAnswer = answerMap.get(paperQuestion.getQuestionId());
            if (question == null || examAnswer == null) {
                continue;
            }
            details.add(new StudentExamAnswerDetailVO(
                    question.getId(),
                    question.getQuestionType(),
                    question.getStem(),
                    question.getOptionA(),
                    question.getOptionB(),
                    question.getOptionC(),
                    question.getOptionD(),
                    examAnswer.getStudentAnswer(),
                    question.getCorrectAnswer(),
                    examAnswer.getIsCorrect(),
                    examAnswer.getScore(),
                    question.getScore(),
                    question.getAnalysis(),
                    parseImageUrls(examAnswer.getImageUrls()),
                    examAnswer.getComment(),
                    examAnswer.getGradedBy(),
                    examAnswer.getGradedTime()
            ));
        }

        return new StudentExamRecordDetailVO(
                record.getId(),
                paper.getId(),
                paper.getTitle(),
                paper.getDurationMinutes(),
                paper.getTotalScore(),
                visibleScore(record),
                record.getSubmitTime(),
                record.getStatus(),
                details
        );
    }

    private Paper requireVisiblePaper(Long studentId, Long paperId, boolean validateTime) {
        Paper paper = paperMapper.selectById(paperId);
        if (paper == null || !PAPER_STATUS_PUBLISHED.equals(paper.getStatus())) {
            throw new BusinessException("试卷不存在");
        }
        SysUser student = sysUserMapper.selectById(studentId);
        if (student == null || !paper.getClassId().equals(student.getClassId())) {
            throw new BusinessException("无权限查看该试卷");
        }
        if (validateTime) {
            LocalDateTime now = LocalDateTime.now();
            if (now.isBefore(paper.getStartTime())) {
                throw new BusinessException("考试尚未开始");
            }
            if (now.isAfter(paper.getEndTime())) {
                throw new BusinessException("考试已结束");
            }
        }
        return paper;
    }

    private List<StudentPaperQuestionVO> loadPaperQuestionVOs(Long paperId) {
        List<PaperQuestion> paperQuestions = paperQuestionMapper.selectList(new LambdaQueryWrapper<PaperQuestion>()
                .eq(PaperQuestion::getPaperId, paperId)
                .orderByAsc(PaperQuestion::getSortNo)
                .orderByAsc(PaperQuestion::getId));
        if (paperQuestions.isEmpty()) {
            return List.of();
        }
        Map<Long, Question> questionMap = questionMapper.selectBatchIds(
                        paperQuestions.stream().map(PaperQuestion::getQuestionId).collect(Collectors.toSet()))
                .stream()
                .collect(Collectors.toMap(Question::getId, Function.identity()));
        paperQuestions = sortPaperQuestionsByType(paperQuestions, questionMap);

        List<StudentPaperQuestionVO> result = new ArrayList<>();
        for (PaperQuestion paperQuestion : paperQuestions) {
            Question question = questionMap.get(paperQuestion.getQuestionId());
            if (question == null) {
                continue;
            }
            result.add(new StudentPaperQuestionVO(
                    question.getId(),
                    question.getQuestionType(),
                    question.getStem(),
                    question.getOptionA(),
                    question.getOptionB(),
                    question.getOptionC(),
                    question.getOptionD(),
                    question.getScore()
            ));
        }
        return result;
    }

    private Set<Long> loadStudentClassIds(Long studentId) {
        SysUser student = sysUserMapper.selectById(studentId);
        if (student == null || student.getClassId() == null) {
            return Set.of();
        }
        return Set.of(student.getClassId());
    }

    private Map<Long, ExamRecord> loadRecordMap(Long studentId, List<Paper> papers) {
        return examRecordMapper.selectList(new LambdaQueryWrapper<ExamRecord>()
                        .eq(ExamRecord::getStudentId, studentId)
                        .in(ExamRecord::getPaperId, papers.stream().map(Paper::getId).collect(Collectors.toSet())))
                .stream()
                .collect(Collectors.toMap(ExamRecord::getPaperId, Function.identity()));
    }

    private ExamRecord getOrCreateActiveRecord(Long studentId, Paper paper) {
        ExamRecord record = examRecordMapper.selectOne(new LambdaQueryWrapper<ExamRecord>()
                .eq(ExamRecord::getStudentId, studentId)
                .eq(ExamRecord::getPaperId, paper.getId())
                .last("LIMIT 1"));
        if (record != null) {
            if (isSubmittedRecord(record)) {
                throw new BusinessException("该试卷已提交，请返回列表查看成绩");
            }
            if (record.getDeadlineTime() != null && LocalDateTime.now().isAfter(record.getDeadlineTime())) {
                throw new BusinessException("答题时间已结束，请联系教师确认试卷状态");
            }
            return record;
        }

        LocalDateTime startTime = LocalDateTime.now();
        LocalDateTime deadlineTime = startTime.plusMinutes(paper.getDurationMinutes());
        if (deadlineTime.isAfter(paper.getEndTime())) {
            deadlineTime = paper.getEndTime();
        }
        ExamRecord newRecord = new ExamRecord();
        newRecord.setPaperId(paper.getId());
        newRecord.setStudentId(studentId);
        newRecord.setTotalScore(BigDecimal.ZERO);
        newRecord.setStartTime(startTime);
        newRecord.setDeadlineTime(deadlineTime);
        newRecord.setStatus(RECORD_STATUS_IN_PROGRESS);
        examRecordMapper.insert(newRecord);
        return newRecord;
    }

    private ExamRecord requireActiveRecord(Long studentId, Paper paper) {
        ExamRecord record = examRecordMapper.selectOne(new LambdaQueryWrapper<ExamRecord>()
                .eq(ExamRecord::getStudentId, studentId)
                .eq(ExamRecord::getPaperId, paper.getId())
                .last("LIMIT 1"));
        if (record == null) {
            return getOrCreateActiveRecord(studentId, paper);
        }
        return record;
    }

    private boolean isSubmittedRecord(ExamRecord record) {
        return record != null
                && (RECORD_STATUS_SUBMITTED.equals(record.getStatus())
                || RECORD_STATUS_GRADED.equals(record.getStatus()));
    }

    private BigDecimal visibleScore(ExamRecord record) {
        if (record == null || !RECORD_STATUS_GRADED.equals(record.getStatus())) {
            return null;
        }
        return record.getTotalScore();
    }

    private Map<Long, SubmittedExamAnswer> buildSubmittedAnswerMap(List<StudentExamAnswerRequest> answerRequests,
                                                                   Set<Long> paperQuestionIds,
                                                                   Map<Long, Question> questionMap) {
        Map<Long, SubmittedExamAnswer> answerMap = new LinkedHashMap<>();
        for (StudentExamAnswerRequest answerRequest : answerRequests) {
            Long questionId = answerRequest.getQuestionId();
            if (!paperQuestionIds.contains(questionId)) {
                throw new BusinessException("提交答案中包含无效题目");
            }
            if (answerMap.containsKey(questionId)) {
                throw new BusinessException("同一道题目不能重复提交答案");
            }
            Question question = questionMap.get(questionId);
            String normalizedAnswer = normalizeStudentAnswer(question, answerRequest.getStudentAnswer());
            List<String> imageUrls = normalizeSubmittedImageUrls(question, answerRequest.getImageUrls());
            answerMap.put(questionId, new SubmittedExamAnswer(normalizedAnswer, imageUrls));
        }
        return answerMap;
    }

    private String normalizeStudentAnswer(Question question, String studentAnswer) {
        if (!StringUtils.hasText(studentAnswer)) {
            return "";
        }
        String normalized = studentAnswer.trim().toUpperCase();
        if (QUESTION_TYPE_SINGLE.equals(question.getQuestionType())) {
            if (Set.of("A", "B", "C", "D").contains(normalized)) {
                return normalized;
            }
            throw new BusinessException("单选题答案只允许为A/B/C/D");
        }
        if (QUESTION_TYPE_JUDGE.equals(question.getQuestionType())) {
            if (Set.of("A", "B").contains(normalized)) {
                return normalized;
            }
            throw new BusinessException("判断题答案只允许为A/B");
        }
        if (QUESTION_TYPE_BLANK.equals(question.getQuestionType())
                || QUESTION_TYPE_SUBJECTIVE.equals(question.getQuestionType())) {
            return studentAnswer.trim();
        }
        throw new BusinessException("暂不支持该题型考试");
    }

    private boolean isAnswerCorrect(Question question, String studentAnswer) {
        if (QUESTION_TYPE_SUBJECTIVE.equals(question.getQuestionType())) {
            return false;
        }
        if (QUESTION_TYPE_BLANK.equals(question.getQuestionType())) {
            return normalizeBlankAnswer(question.getCorrectAnswer())
                    .equals(normalizeBlankAnswer(studentAnswer));
        }
        return Objects.equals(studentAnswer, question.getCorrectAnswer());
    }

    private List<String> normalizeSubmittedImageUrls(Question question, List<String> imageUrls) {
        if (imageUrls == null || imageUrls.isEmpty()) {
            return List.of();
        }
        if (!QUESTION_TYPE_SUBJECTIVE.equals(question.getQuestionType())) {
            throw new BusinessException("只有主观题允许上传答题图片");
        }
        if (imageUrls.size() > MAX_SUBJECTIVE_IMAGE_COUNT) {
            throw new BusinessException("每道主观题最多上传3张图片");
        }
        List<String> normalizedUrls = new ArrayList<>();
        for (String imageUrl : imageUrls) {
            if (StringUtils.hasText(imageUrl)) {
                normalizedUrls.add(imageUrl.trim());
            }
        }
        return normalizedUrls;
    }

    private String toImageUrlsJson(List<String> imageUrls) {
        if (imageUrls == null || imageUrls.isEmpty()) {
            return null;
        }
        try {
            return objectMapper.writeValueAsString(imageUrls);
        } catch (Exception ex) {
            throw new BusinessException("答题图片数据保存失败");
        }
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

    private String normalizeBlankAnswer(String answer) {
        if (!StringUtils.hasText(answer)) {
            return "";
        }
        return answer.trim();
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

    private int questionTypeOrder(Question question) {
        if (question == null || question.getQuestionType() == null) {
            return 99;
        }
        return switch (question.getQuestionType()) {
            case QUESTION_TYPE_SINGLE -> 1;
            case QUESTION_TYPE_JUDGE -> 2;
            case QUESTION_TYPE_BLANK -> 3;
            case QUESTION_TYPE_SUBJECTIVE -> 4;
            default -> 99;
        };
    }

    private record SubmittedExamAnswer(String studentAnswer, List<String> imageUrls) {

        private static SubmittedExamAnswer empty() {
            return new SubmittedExamAnswer("", List.of());
        }
    }
}
