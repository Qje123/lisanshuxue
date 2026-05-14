package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.TeacherExamAnswerGradeRequest;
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
import com.xxx.discretelearning.service.TeacherExamResultService;
import com.xxx.discretelearning.vo.TeacherExamAnswerDetailVO;
import com.xxx.discretelearning.vo.TeacherExamRecordDetailVO;
import com.xxx.discretelearning.vo.TeacherExamRecordVO;
import com.xxx.discretelearning.vo.TeacherExamStatisticsVO;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class TeacherExamResultServiceImpl implements TeacherExamResultService {

    private static final String PAPER_STATUS_PUBLISHED = "PUBLISHED";
    private static final String PAPER_STATUS_CANCELLED = "CANCELLED";
    private static final String RECORD_STATUS_SUBMITTED = "SUBMITTED";
    private static final String RECORD_STATUS_GRADED = "GRADED";
    private static final String QUESTION_TYPE_SINGLE = "SINGLE";
    private static final String QUESTION_TYPE_JUDGE = "JUDGE";
    private static final String QUESTION_TYPE_BLANK = "BLANK";
    private static final String QUESTION_TYPE_SUBJECTIVE = "SUBJECTIVE";

    private final PaperMapper paperMapper;
    private final ClassInfoMapper classInfoMapper;
    private final ExamRecordMapper examRecordMapper;
    private final ExamAnswerMapper examAnswerMapper;
    private final SysUserMapper sysUserMapper;
    private final PaperQuestionMapper paperQuestionMapper;
    private final QuestionMapper questionMapper;
    private final ObjectMapper objectMapper;

    public TeacherExamResultServiceImpl(PaperMapper paperMapper,
                                        ClassInfoMapper classInfoMapper,
                                        ExamRecordMapper examRecordMapper,
                                        ExamAnswerMapper examAnswerMapper,
                                        SysUserMapper sysUserMapper,
                                        PaperQuestionMapper paperQuestionMapper,
                                        QuestionMapper questionMapper,
                                        ObjectMapper objectMapper) {
        this.paperMapper = paperMapper;
        this.classInfoMapper = classInfoMapper;
        this.examRecordMapper = examRecordMapper;
        this.examAnswerMapper = examAnswerMapper;
        this.sysUserMapper = sysUserMapper;
        this.paperQuestionMapper = paperQuestionMapper;
        this.questionMapper = questionMapper;
        this.objectMapper = objectMapper;
    }

    @Override
    public List<TeacherExamRecordVO> listPaperExamResults(Long teacherId, Long paperId) {
        Paper paper = requireTeacherPaper(teacherId, paperId);
        List<ExamRecord> records = examRecordMapper.selectList(new LambdaQueryWrapper<ExamRecord>()
                .eq(ExamRecord::getPaperId, paperId)
                .in(ExamRecord::getStatus, List.of(RECORD_STATUS_SUBMITTED, RECORD_STATUS_GRADED))
                .orderByDesc(ExamRecord::getSubmitTime)
                .orderByDesc(ExamRecord::getId));
        Map<Long, SysUser> studentMap = loadStudentMap(records);
        return records.stream()
                .map(record -> {
                    SysUser user = studentMap.get(record.getStudentId());
                    return new TeacherExamRecordVO(
                            record.getId(),
                            record.getStudentId(),
                            resolveStudentName(user),
                            record.getTotalScore(),
                            paper.getTotalScore(),
                            record.getSubmitTime(),
                            record.getStatus()
                    );
                })
                .toList();
    }

    @Override
    public TeacherExamRecordDetailVO getRecordDetail(Long teacherId, Long recordId) {
        ExamRecord record = requireSubmittedRecord(recordId);
        Paper paper = requireTeacherPaper(teacherId, record.getPaperId());
        return buildRecordDetail(record, paper);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public TeacherExamRecordDetailVO gradeSubjectiveAnswer(Long teacherId, Long recordId, TeacherExamAnswerGradeRequest request) {
        ExamRecord record = requireSubmittedRecord(recordId);
        Paper paper = requireTeacherPaper(teacherId, record.getPaperId());
        Question question = requirePaperQuestion(paper.getId(), request.getQuestionId());
        if (!QUESTION_TYPE_SUBJECTIVE.equals(question.getQuestionType())) {
            throw new BusinessException("只有主观题需要人工批改");
        }
        if (request.getScore().compareTo(question.getScore()) > 0) {
            throw new BusinessException("主观题得分不能超过题目满分");
        }

        ExamAnswer answer = examAnswerMapper.selectOne(new LambdaQueryWrapper<ExamAnswer>()
                .eq(ExamAnswer::getRecordId, recordId)
                .eq(ExamAnswer::getQuestionId, request.getQuestionId())
                .last("LIMIT 1"));
        if (answer == null) {
            throw new BusinessException("学生答题记录不存在");
        }

        answer.setScore(request.getScore());
        answer.setIsCorrect(request.getScore().compareTo(BigDecimal.ZERO) > 0 ? 1 : 0);
        answer.setComment(null);
        answer.setGradedBy(teacherId);
        answer.setGradedTime(LocalDateTime.now());
        examAnswerMapper.updateById(answer);

        record.setTotalScore(sumRecordScore(recordId));
        record.setStatus(allSubjectiveAnswersGraded(record.getId(), paper.getId()) ? RECORD_STATUS_GRADED : RECORD_STATUS_SUBMITTED);
        examRecordMapper.updateById(record);
        return buildRecordDetail(record, paper);
    }

    @Override
    public TeacherExamStatisticsVO getPaperStatistics(Long teacherId, Long paperId) {
        Paper paper = requireTeacherPaper(teacherId, paperId);
        ExamStatistics statistics = buildStatistics(examRecordMapper.selectList(new LambdaQueryWrapper<ExamRecord>()
                .eq(ExamRecord::getPaperId, paperId)
                .in(ExamRecord::getStatus, List.of(RECORD_STATUS_SUBMITTED, RECORD_STATUS_GRADED))));
        return new TeacherExamStatisticsVO(
                paper.getId(),
                paper.getTitle(),
                statistics.submitCount(),
                statistics.gradedCount(),
                statistics.pendingCount(),
                statistics.averageScore(),
                statistics.maxScore(),
                statistics.minScore()
        );
    }

    private TeacherExamRecordDetailVO buildRecordDetail(ExamRecord record, Paper paper) {
        SysUser student = sysUserMapper.selectById(record.getStudentId());
        Map<Long, ExamAnswer> answerMap = examAnswerMapper.selectList(new LambdaQueryWrapper<ExamAnswer>()
                        .eq(ExamAnswer::getRecordId, record.getId()))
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

        List<TeacherExamAnswerDetailVO> answers = new ArrayList<>();
        for (PaperQuestion paperQuestion : paperQuestions) {
            Question question = questionMap.get(paperQuestion.getQuestionId());
            ExamAnswer examAnswer = answerMap.get(paperQuestion.getQuestionId());
            if (question == null || examAnswer == null) {
                continue;
            }
            answers.add(new TeacherExamAnswerDetailVO(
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

        return new TeacherExamRecordDetailVO(
                record.getId(),
                paper.getId(),
                resolveStudentName(student),
                paper.getTitle(),
                record.getTotalScore(),
                paper.getTotalScore(),
                record.getSubmitTime(),
                record.getStatus(),
                answers
        );
    }

    private ExamRecord requireSubmittedRecord(Long recordId) {
        ExamRecord record = examRecordMapper.selectById(recordId);
        if (record == null || !List.of(RECORD_STATUS_SUBMITTED, RECORD_STATUS_GRADED).contains(record.getStatus())) {
            throw new BusinessException("考试记录不存在");
        }
        return record;
    }

    private Question requirePaperQuestion(Long paperId, Long questionId) {
        Long count = paperQuestionMapper.selectCount(new LambdaQueryWrapper<PaperQuestion>()
                .eq(PaperQuestion::getPaperId, paperId)
                .eq(PaperQuestion::getQuestionId, questionId));
        if (count == null || count == 0) {
            throw new BusinessException("题目不属于该试卷");
        }
        Question question = questionMapper.selectById(questionId);
        if (question == null) {
            throw new BusinessException("题目不存在");
        }
        return question;
    }

    private BigDecimal sumRecordScore(Long recordId) {
        return examAnswerMapper.selectList(new LambdaQueryWrapper<ExamAnswer>()
                        .eq(ExamAnswer::getRecordId, recordId))
                .stream()
                .map(ExamAnswer::getScore)
                .filter(Objects::nonNull)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
    }

    private boolean allSubjectiveAnswersGraded(Long recordId, Long paperId) {
        List<PaperQuestion> paperQuestions = paperQuestionMapper.selectList(new LambdaQueryWrapper<PaperQuestion>()
                .eq(PaperQuestion::getPaperId, paperId));
        if (paperQuestions.isEmpty()) {
            return true;
        }
        Map<Long, Question> questionMap = questionMapper.selectBatchIds(
                        paperQuestions.stream().map(PaperQuestion::getQuestionId).collect(Collectors.toSet()))
                .stream()
                .collect(Collectors.toMap(Question::getId, Function.identity()));
        Map<Long, ExamAnswer> answerMap = examAnswerMapper.selectList(new LambdaQueryWrapper<ExamAnswer>()
                        .eq(ExamAnswer::getRecordId, recordId))
                .stream()
                .collect(Collectors.toMap(ExamAnswer::getQuestionId, Function.identity()));
        for (PaperQuestion paperQuestion : paperQuestions) {
            Question question = questionMap.get(paperQuestion.getQuestionId());
            if (question != null && QUESTION_TYPE_SUBJECTIVE.equals(question.getQuestionType())) {
                ExamAnswer answer = answerMap.get(question.getId());
                if (answer == null || answer.getGradedTime() == null) {
                    return false;
                }
            }
        }
        return true;
    }

    private Map<Long, SysUser> loadStudentMap(List<ExamRecord> records) {
        if (records.isEmpty()) {
            return Map.of();
        }
        return sysUserMapper.selectBatchIds(records.stream().map(ExamRecord::getStudentId).collect(Collectors.toSet()))
                .stream()
                .collect(Collectors.toMap(SysUser::getId, Function.identity()));
    }

    private ExamStatistics buildStatistics(List<ExamRecord> records) {
        List<ExamRecord> safeRecords = records == null ? List.of() : records;
        int participantCount = safeRecords.size();
        List<ExamRecord> gradedRecords = safeRecords.stream()
                .filter(record -> RECORD_STATUS_GRADED.equals(record.getStatus()))
                .toList();
        int gradedCount = gradedRecords.size();
        int pendingCount = participantCount - gradedCount;
        BigDecimal averageScore = BigDecimal.ZERO;
        BigDecimal maxScore = BigDecimal.ZERO;
        BigDecimal minScore = BigDecimal.ZERO;
        if (!gradedRecords.isEmpty()) {
            BigDecimal total = gradedRecords.stream()
                    .map(ExamRecord::getTotalScore)
                    .reduce(BigDecimal.ZERO, BigDecimal::add);
            averageScore = total.divide(BigDecimal.valueOf(gradedRecords.size()), 2, RoundingMode.HALF_UP);
            maxScore = gradedRecords.stream()
                    .map(ExamRecord::getTotalScore)
                    .max(BigDecimal::compareTo)
                    .orElse(BigDecimal.ZERO);
            minScore = gradedRecords.stream()
                    .map(ExamRecord::getTotalScore)
                    .min(BigDecimal::compareTo)
                    .orElse(BigDecimal.ZERO);
        }
        return new ExamStatistics(participantCount, gradedCount, pendingCount, averageScore, maxScore, minScore);
    }

    private Paper requireTeacherPaper(Long teacherId, Long paperId) {
        Paper paper = paperMapper.selectById(paperId);
        if (paper == null || !teacherId.equals(paper.getTeacherId())) {
            throw new BusinessException("试卷不存在");
        }
        if (!List.of(PAPER_STATUS_PUBLISHED, PAPER_STATUS_CANCELLED).contains(paper.getStatus())) {
            throw new BusinessException("当前试卷暂无考试结果");
        }
        return paper;
    }

    private String resolveStudentName(SysUser student) {
        if (student == null) {
            return null;
        }
        if (StringUtils.hasText(student.getRealName())) {
            return student.getRealName();
        }
        return student.getUsername();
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

    private record ExamStatistics(Integer submitCount,
                                  Integer gradedCount,
                                  Integer pendingCount,
                                  BigDecimal averageScore,
                                  BigDecimal maxScore,
                                  BigDecimal minScore) {
    }
}
