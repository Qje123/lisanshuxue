package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.exception.BusinessException;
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
import com.xxx.discretelearning.service.TeacherExamResultService;
import com.xxx.discretelearning.vo.TeacherExamAnswerDetailVO;
import com.xxx.discretelearning.vo.TeacherExamRecordDetailVO;
import com.xxx.discretelearning.vo.TeacherExamRecordVO;
import com.xxx.discretelearning.vo.TeacherExamStatisticsVO;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class TeacherExamResultServiceImpl implements TeacherExamResultService {

    private static final String PAPER_STATUS_PUBLISHED = "PUBLISHED";
    private static final String PAPER_STATUS_CANCELLED = "CANCELLED";
    private static final String RECORD_STATUS_SUBMITTED = "SUBMITTED";

    private final PaperMapper paperMapper;
    private final ClassInfoMapper classInfoMapper;
    private final ExamRecordMapper examRecordMapper;
    private final ExamAnswerMapper examAnswerMapper;
    private final SysUserMapper sysUserMapper;
    private final PaperQuestionMapper paperQuestionMapper;
    private final QuestionMapper questionMapper;

    public TeacherExamResultServiceImpl(PaperMapper paperMapper,
                                        ClassInfoMapper classInfoMapper,
                                        ExamRecordMapper examRecordMapper,
                                        ExamAnswerMapper examAnswerMapper,
                                        SysUserMapper sysUserMapper,
                                        PaperQuestionMapper paperQuestionMapper,
                                        QuestionMapper questionMapper) {
        this.paperMapper = paperMapper;
        this.classInfoMapper = classInfoMapper;
        this.examRecordMapper = examRecordMapper;
        this.examAnswerMapper = examAnswerMapper;
        this.sysUserMapper = sysUserMapper;
        this.paperQuestionMapper = paperQuestionMapper;
        this.questionMapper = questionMapper;
    }

    @Override
    public List<TeacherExamRecordVO> listPaperExamResults(Long teacherId, Long paperId) {
        Paper paper = requireTeacherPaper(teacherId, paperId);
        List<ExamRecord> records = examRecordMapper.selectList(new LambdaQueryWrapper<ExamRecord>()
                .eq(ExamRecord::getPaperId, paperId)
                .eq(ExamRecord::getStatus, RECORD_STATUS_SUBMITTED)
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
                            record.getSubmitTime()
                    );
                })
                .toList();
    }

    @Override
    public TeacherExamRecordDetailVO getRecordDetail(Long teacherId, Long recordId) {
        ExamRecord record = examRecordMapper.selectById(recordId);
        if (record == null) {
            throw new BusinessException("考试记录不存在");
        }
        Paper paper = requireTeacherPaper(teacherId, record.getPaperId());
        SysUser student = sysUserMapper.selectById(record.getStudentId());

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
                    question.getAnalysis()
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
                answers
        );
    }

    @Override
    public TeacherExamStatisticsVO getPaperStatistics(Long teacherId, Long paperId) {
        Paper paper = requireTeacherPaper(teacherId, paperId);
        ExamStatistics statistics = buildStatistics(examRecordMapper.selectList(new LambdaQueryWrapper<ExamRecord>()
                .eq(ExamRecord::getPaperId, paperId)
                .eq(ExamRecord::getStatus, RECORD_STATUS_SUBMITTED)));
        return new TeacherExamStatisticsVO(
                paper.getId(),
                paper.getTitle(),
                statistics.submitCount(),
                statistics.averageScore(),
                statistics.maxScore(),
                statistics.minScore()
        );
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
        BigDecimal averageScore = BigDecimal.ZERO;
        BigDecimal maxScore = BigDecimal.ZERO;
        BigDecimal minScore = BigDecimal.ZERO;
        if (!safeRecords.isEmpty()) {
            BigDecimal total = safeRecords.stream()
                    .map(ExamRecord::getTotalScore)
                    .reduce(BigDecimal.ZERO, BigDecimal::add);
            averageScore = total.divide(BigDecimal.valueOf(safeRecords.size()), 2, RoundingMode.HALF_UP);
            maxScore = safeRecords.stream()
                    .map(ExamRecord::getTotalScore)
                    .max(BigDecimal::compareTo)
                    .orElse(BigDecimal.ZERO);
            minScore = safeRecords.stream()
                    .map(ExamRecord::getTotalScore)
                    .min(BigDecimal::compareTo)
                    .orElse(BigDecimal.ZERO);
        }
        return new ExamStatistics(participantCount, averageScore, maxScore, minScore);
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
        return student.getUsername();
    }

    private record ExamStatistics(Integer submitCount,
                                  BigDecimal averageScore,
                                  BigDecimal maxScore,
                                  BigDecimal minScore) {
    }
}
