package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.TeacherQuestionCreateRequest;
import com.xxx.discretelearning.dto.TeacherQuestionUpdateRequest;
import com.xxx.discretelearning.entity.Chapter;
import com.xxx.discretelearning.entity.PaperQuestion;
import com.xxx.discretelearning.entity.Question;
import com.xxx.discretelearning.mapper.ChapterMapper;
import com.xxx.discretelearning.mapper.PaperQuestionMapper;
import com.xxx.discretelearning.mapper.QuestionMapper;
import com.xxx.discretelearning.service.QuestionService;
import com.xxx.discretelearning.vo.QuestionImportResultVO;
import com.xxx.discretelearning.vo.QuestionVO;
import org.apache.commons.csv.CSVFormat;
import org.apache.commons.csv.CSVParser;
import org.apache.commons.csv.CSVRecord;
import org.apache.poi.ss.usermodel.DataFormatter;
import org.apache.poi.ss.usermodel.Row;
import org.apache.poi.ss.usermodel.Sheet;
import org.apache.poi.ss.usermodel.Workbook;
import org.apache.poi.ss.usermodel.WorkbookFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.InputStreamReader;
import java.io.Reader;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

@Service
public class QuestionServiceImpl implements QuestionService {

    private static final String QUESTION_TYPE_SINGLE = "SINGLE";
    private static final String QUESTION_TYPE_JUDGE = "JUDGE";
    private static final String QUESTION_TYPE_BLANK = "BLANK";
    private static final String QUESTION_TYPE_SUBJECTIVE = "SUBJECTIVE";
    private static final String DIFFICULTY_EASY = "EASY";
    private static final String DIFFICULTY_MEDIUM = "MEDIUM";
    private static final String DIFFICULTY_HARD = "HARD";
    private static final BigDecimal SCORE_JUDGE = BigDecimal.valueOf(2);
    private static final BigDecimal SCORE_SINGLE = BigDecimal.valueOf(3);
    private static final BigDecimal SCORE_BLANK = BigDecimal.valueOf(5);
    private static final BigDecimal SCORE_SUBJECTIVE = BigDecimal.valueOf(10);
    private static final String JUDGE_OPTION_A = "正确";
    private static final String JUDGE_OPTION_B = "错误";
    private static final List<String> REQUIRED_IMPORT_HEADERS = List.of("章节标题", "题型", "难度", "题干", "选项A", "选项B", "选项C", "选项D", "正确答案", "解析");

    private final QuestionMapper questionMapper;
    private final ChapterMapper chapterMapper;
    private final PaperQuestionMapper paperQuestionMapper;

    public QuestionServiceImpl(QuestionMapper questionMapper,
                               ChapterMapper chapterMapper,
                               PaperQuestionMapper paperQuestionMapper) {
        this.questionMapper = questionMapper;
        this.chapterMapper = chapterMapper;
        this.paperQuestionMapper = paperQuestionMapper;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public QuestionVO create(Long teacherId, TeacherQuestionCreateRequest request) {
        Chapter chapter = requireOwnedChapter(teacherId, request.getChapterId());
        Question question = new Question();
        fillQuestion(question, teacherId, chapter.getId(), request.getQuestionType(), request.getDifficulty(), request.getStem(),
                request.getOptionA(), request.getOptionB(), request.getOptionC(), request.getOptionD(),
                request.getCorrectAnswer(), request.getAnalysis());
        question.setCreateTime(LocalDateTime.now());
        question.setUpdateTime(LocalDateTime.now());
        questionMapper.insert(question);
        return toVO(question);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void update(Long teacherId, Long questionId, TeacherQuestionUpdateRequest request) {
        Question question = requireOwnedQuestion(teacherId, questionId);
        Chapter chapter = requireOwnedChapter(teacherId, request.getChapterId());
        fillQuestion(question, teacherId, chapter.getId(), request.getQuestionType(), request.getDifficulty(), request.getStem(),
                request.getOptionA(), request.getOptionB(), request.getOptionC(), request.getOptionD(),
                request.getCorrectAnswer(), request.getAnalysis());
        question.setUpdateTime(LocalDateTime.now());
        questionMapper.updateById(question);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void delete(Long teacherId, Long questionId) {
        requireOwnedQuestion(teacherId, questionId);
        Long referenceCount = paperQuestionMapper.selectCount(new LambdaQueryWrapper<PaperQuestion>()
                .eq(PaperQuestion::getQuestionId, questionId));
        if (referenceCount != null && referenceCount > 0) {
            throw new BusinessException("该题目已被试卷使用，不能删除");
        }
        questionMapper.deleteById(questionId);
    }

    @Override
    public List<QuestionVO> list(Long teacherId, Long chapterId, String questionType, String difficulty, String keyword) {
        LambdaQueryWrapper<Question> wrapper = new LambdaQueryWrapper<Question>()
                .eq(Question::getTeacherId, teacherId)
                .orderByDesc(Question::getUpdateTime)
                .orderByDesc(Question::getCreateTime);
        if (chapterId != null) {
            requireOwnedChapter(teacherId, chapterId);
            wrapper.eq(Question::getChapterId, chapterId);
        }
        if (StringUtils.hasText(questionType)) {
            wrapper.eq(Question::getQuestionType, normalizeQuestionType(questionType));
        }
        if (StringUtils.hasText(difficulty)) {
            wrapper.eq(Question::getDifficulty, normalizeDifficulty(difficulty));
        }
        if (StringUtils.hasText(keyword)) {
            wrapper.like(Question::getStem, keyword);
        }
        return questionMapper.selectList(wrapper).stream().map(this::toVO).toList();
    }

    @Override
    public QuestionVO getById(Long teacherId, Long questionId) {
        return toVO(requireOwnedQuestion(teacherId, questionId));
    }

    @Override
    public QuestionImportResultVO importCsv(Long teacherId, MultipartFile file) {
        String fileType = validateImportFile(file);
        if ("xlsx".equals(fileType)) {
            return importXlsxQuestions(teacherId, file);
        }
        return importCsvQuestions(teacherId, file);
    }

    private QuestionImportResultVO importCsvQuestions(Long teacherId, MultipartFile file) {
        try (Reader reader = new InputStreamReader(file.getInputStream(), StandardCharsets.UTF_8);
             CSVParser parser = CSVFormat.DEFAULT.builder()
                     .setHeader()
                     .setSkipHeaderRecord(true)
                     .setIgnoreEmptyLines(true)
                     .setTrim(true)
                     .build()
                     .parse(reader)) {
            Map<String, String> headerLookup = buildImportHeaderLookup(parser.getHeaderMap());
            validateImportHeaders(headerLookup);

            List<ImportRowData> rows = new ArrayList<>();
            for (CSVRecord record : parser) {
                Map<String, String> cells = extractImportCells(record, headerLookup);
                if (!isBlankImportRecord(cells)) {
                    rows.add(new ImportRowData(record.getRecordNumber() + 1, cells));
                }
            }
            return importQuestionRows(teacherId, rows);
        } catch (IOException ex) {
            throw new BusinessException("读取导入文件失败");
        }
    }

    private QuestionImportResultVO importXlsxQuestions(Long teacherId, MultipartFile file) {
        try (Workbook workbook = WorkbookFactory.create(file.getInputStream())) {
            if (workbook.getNumberOfSheets() <= 0) {
                throw new BusinessException("Excel文件中没有可用工作表");
            }
            Sheet sheet = workbook.getSheetAt(0);
            Row headerRow = sheet.getRow(sheet.getFirstRowNum());
            if (headerRow == null) {
                throw new BusinessException("Excel文件缺少表头");
            }
            DataFormatter formatter = new DataFormatter();
            Map<String, Integer> rawHeaderMap = new LinkedHashMap<>();
            short lastCellNum = headerRow.getLastCellNum();
            if (lastCellNum <= 0) {
                throw new BusinessException("Excel文件缺少表头");
            }
            for (int cellIndex = 0; cellIndex < lastCellNum; cellIndex++) {
                String headerValue = formatter.formatCellValue(headerRow.getCell(cellIndex));
                if (StringUtils.hasText(headerValue)) {
                    rawHeaderMap.put(headerValue.trim(), cellIndex);
                }
            }

            Map<String, String> headerLookup = buildImportHeaderLookup(rawHeaderMap);
            validateImportHeaders(headerLookup);

            List<ImportRowData> rows = new ArrayList<>();
            for (int rowIndex = headerRow.getRowNum() + 1; rowIndex <= sheet.getLastRowNum(); rowIndex++) {
                Row row = sheet.getRow(rowIndex);
                Map<String, String> cells = new HashMap<>();
                for (Map.Entry<String, String> entry : headerLookup.entrySet()) {
                    Integer cellIndex = rawHeaderMap.get(entry.getValue());
                    String value = "";
                    if (row != null && cellIndex != null) {
                        value = formatter.formatCellValue(row.getCell(cellIndex));
                    }
                    cells.put(entry.getKey(), value == null ? "" : value.trim());
                }
                if (!isBlankImportRecord(cells)) {
                    rows.add(new ImportRowData(rowIndex + 1L, cells));
                }
            }
            return importQuestionRows(teacherId, rows);
        } catch (BusinessException ex) {
            throw ex;
        } catch (IOException ex) {
            throw new BusinessException("读取导入文件失败");
        } catch (Exception ex) {
            throw new BusinessException("Excel文件解析失败，请检查文件内容");
        }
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

    private Question requireOwnedQuestion(Long teacherId, Long questionId) {
        Question question = questionMapper.selectOne(new LambdaQueryWrapper<Question>()
                .eq(Question::getId, questionId)
                .eq(Question::getTeacherId, teacherId)
                .last("LIMIT 1"));
        if (question == null) {
            throw new BusinessException("题目不存在或无权限操作");
        }
        return question;
    }

    private void fillQuestion(Question question,
                              Long teacherId,
                              Long chapterId,
                              String questionType,
                              String difficulty,
                              String stem,
                              String optionA,
                              String optionB,
                              String optionC,
                              String optionD,
                              String correctAnswer,
                              String analysis) {
        String normalizedQuestionType = normalizeQuestionType(questionType);
        String normalizedDifficulty = normalizeDifficulty(difficulty);
        String normalizedCorrectAnswer = normalizeCorrectAnswer(correctAnswer);
        validateQuestion(normalizedQuestionType, optionA, optionB, optionC, optionD, normalizedCorrectAnswer);
        if (!QUESTION_TYPE_BLANK.equals(normalizedQuestionType)
                && !QUESTION_TYPE_SUBJECTIVE.equals(normalizedQuestionType)) {
            normalizedCorrectAnswer = normalizedCorrectAnswer.toUpperCase(Locale.ROOT);
        }

        question.setChapterId(chapterId);
        question.setTeacherId(teacherId);
        question.setQuestionType(normalizedQuestionType);
        question.setDifficulty(normalizedDifficulty);
        question.setStem(stem.trim());
        question.setOptionA(trimToNull(optionA));
        question.setOptionB(trimToNull(optionB));
        question.setOptionC(trimToNull(optionC));
        question.setOptionD(trimToNull(optionD));
        question.setCorrectAnswer(normalizedCorrectAnswer);
        question.setAnalysis(analysis.trim());
        question.setScore(getFixedScore(normalizedQuestionType));
    }

    private String normalizeQuestionType(String questionType) {
        String normalized = questionType == null ? "" : questionType.trim().toUpperCase(Locale.ROOT);
        if (QUESTION_TYPE_SINGLE.equals(normalized)
                || QUESTION_TYPE_JUDGE.equals(normalized)
                || QUESTION_TYPE_BLANK.equals(normalized)
                || QUESTION_TYPE_SUBJECTIVE.equals(normalized)) {
            return normalized;
        }
        throw new BusinessException("题型只允许为SINGLE、JUDGE、BLANK或SUBJECTIVE");
    }

    private String normalizeDifficulty(String difficulty) {
        String normalized = normalizeImportToken(difficulty).toUpperCase(Locale.ROOT);
        if ("EASY".equals(normalized) || "简单".equals(normalized)) {
            return DIFFICULTY_EASY;
        }
        if ("MEDIUM".equals(normalized) || "中等".equals(normalized) || "一般".equals(normalized)) {
            return DIFFICULTY_MEDIUM;
        }
        if ("HARD".equals(normalized) || "困难".equals(normalized) || "较难".equals(normalized)) {
            return DIFFICULTY_HARD;
        }
        throw new BusinessException("难度只允许为EASY、MEDIUM、HARD、简单、中等或困难");
    }

    private BigDecimal getFixedScore(String questionType) {
        return switch (questionType) {
            case QUESTION_TYPE_JUDGE -> SCORE_JUDGE;
            case QUESTION_TYPE_SINGLE -> SCORE_SINGLE;
            case QUESTION_TYPE_BLANK -> SCORE_BLANK;
            case QUESTION_TYPE_SUBJECTIVE -> SCORE_SUBJECTIVE;
            default -> throw new BusinessException("题型不正确");
        };
    }

    private String normalizeCorrectAnswer(String correctAnswer) {
        if (!StringUtils.hasText(correctAnswer)) {
            throw new BusinessException("正确答案不能为空");
        }
        return correctAnswer.trim();
    }

    private void validateQuestion(String questionType,
                                  String optionA,
                                  String optionB,
                                  String optionC,
                                  String optionD,
                                  String correctAnswer) {
        if (QUESTION_TYPE_SINGLE.equals(questionType)) {
            if (StringUtils.hasText(optionA) || StringUtils.hasText(optionB)
                    || StringUtils.hasText(optionC) || StringUtils.hasText(optionD)) {
                if (!StringUtils.hasText(optionA) || !StringUtils.hasText(optionB)
                        || !StringUtils.hasText(optionC) || !StringUtils.hasText(optionD)) {
                    throw new BusinessException("单选题必须填写A、B、C、D四个选项");
                }
            }
            if (!StringUtils.hasText(optionA) || !StringUtils.hasText(optionB)
                    || !StringUtils.hasText(optionC) || !StringUtils.hasText(optionD)) {
                throw new BusinessException("单选题必须填写A、B、C、D四个选项");
            }
            String normalizedCorrectAnswer = correctAnswer.toUpperCase(Locale.ROOT);
            if (!List.of("A", "B", "C", "D").contains(normalizedCorrectAnswer)) {
                throw new BusinessException("单选题正确答案只允许为A、B、C、D");
            }
            return;
        }
        if (QUESTION_TYPE_BLANK.equals(questionType) || QUESTION_TYPE_SUBJECTIVE.equals(questionType)) {
            if (StringUtils.hasText(optionA) || StringUtils.hasText(optionB)
                    || StringUtils.hasText(optionC) || StringUtils.hasText(optionD)) {
                throw new BusinessException(QUESTION_TYPE_SUBJECTIVE.equals(questionType)
                        ? "主观题不允许填写选项"
                        : "填空题不允许填写选项");
            }
            if (!StringUtils.hasText(correctAnswer)) {
                throw new BusinessException(QUESTION_TYPE_SUBJECTIVE.equals(questionType)
                        ? "主观题参考答案不能为空"
                        : "填空题正确答案不能为空");
            }
            return;
        }
        if (!StringUtils.hasText(optionA) || !StringUtils.hasText(optionB)) {
            throw new BusinessException("判断题必须填写A、B两个选项");
        }
        if (StringUtils.hasText(optionC) || StringUtils.hasText(optionD)) {
            throw new BusinessException("判断题的C、D选项必须为空");
        }
        if (!JUDGE_OPTION_A.equals(optionA.trim()) || !JUDGE_OPTION_B.equals(optionB.trim())) {
            throw new BusinessException("判断题选项必须固定为A=正确，B=错误");
        }
        String normalizedCorrectAnswer = correctAnswer.toUpperCase(Locale.ROOT);
        if (!List.of("A", "B").contains(normalizedCorrectAnswer)) {
            throw new BusinessException("判断题正确答案只允许为A或B");
        }
    }

    private String trimToNull(String value) {
        if (!StringUtils.hasText(value)) {
            return null;
        }
        return value.trim();
    }

    private QuestionImportResultVO importQuestionRows(Long teacherId, List<ImportRowData> rows) {
        if (rows.isEmpty()) {
            throw new BusinessException("导入文件中没有可用题目数据");
        }
        Map<String, List<Chapter>> chapterMap = loadTeacherChapterMap(teacherId);
        int totalCount = 0;
        int successCount = 0;
        List<String> failureMessages = new ArrayList<>();
        for (ImportRowData row : rows) {
            totalCount += 1;
            try {
                importQuestionRecord(teacherId, row.cells(), chapterMap);
                successCount += 1;
            } catch (BusinessException ex) {
                failureMessages.add(buildImportRowErrorMessage(row.rowNumber(), ex.getMessage()));
            }
        }
        return new QuestionImportResultVO(totalCount, successCount, failureMessages.size(), failureMessages);
    }

    private String validateImportFile(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw new BusinessException("请先选择要导入的文件");
        }
        String originalFilename = file.getOriginalFilename();
        String normalizedFileName = originalFilename == null ? "" : originalFilename.trim().toLowerCase(Locale.ROOT);
        if (normalizedFileName.endsWith(".csv")) {
            return "csv";
        }
        if (normalizedFileName.endsWith(".xlsx")) {
            return "xlsx";
        }
        throw new BusinessException("批量导入只支持CSV或Excel xlsx文件");
    }

    private Map<String, List<Chapter>> loadTeacherChapterMap(Long teacherId) {
        Map<String, List<Chapter>> chapterMap = new HashMap<>();
        List<Chapter> chapters = chapterMapper.selectList(new LambdaQueryWrapper<Chapter>()
                .eq(Chapter::getTeacherId, teacherId));
        for (Chapter chapter : chapters) {
            String key = normalizeChapterTitle(chapter.getTitle());
            chapterMap.computeIfAbsent(key, ignored -> new ArrayList<>()).add(chapter);
        }
        return chapterMap;
    }

    private Map<String, String> buildImportHeaderLookup(Map<String, Integer> rawHeaderMap) {
        Map<String, String> headerLookup = new HashMap<>();
        for (String rawHeader : rawHeaderMap.keySet()) {
            String canonicalHeader = toCanonicalImportHeader(rawHeader);
            if (canonicalHeader != null) {
                headerLookup.put(canonicalHeader, rawHeader);
            }
        }
        return headerLookup;
    }

    private void validateImportHeaders(Map<String, String> headerLookup) {
        for (String requiredHeader : REQUIRED_IMPORT_HEADERS) {
            if (!headerLookup.containsKey(requiredHeader)) {
                throw new BusinessException("导入模板不正确，缺少列：" + requiredHeader);
            }
        }
    }

    private Map<String, String> extractImportCells(CSVRecord record, Map<String, String> headerLookup) {
        Map<String, String> cells = new HashMap<>();
        for (String header : REQUIRED_IMPORT_HEADERS) {
            cells.put(header, getImportCell(record, headerLookup, header));
        }
        return cells;
    }

    private boolean isBlankImportRecord(Map<String, String> cells) {
        for (String header : REQUIRED_IMPORT_HEADERS) {
            if (StringUtils.hasText(cells.get(header))) {
                return false;
            }
        }
        return true;
    }

    private void importQuestionRecord(Long teacherId, Map<String, String> cells, Map<String, List<Chapter>> chapterMap) {
        Long chapterId = resolveImportChapterId(cells, chapterMap);
        String questionType = normalizeImportedQuestionType(getRequiredImportCell(cells, "题型"));
        String difficulty = getRequiredImportCell(cells, "难度");
        String stem = getRequiredImportCell(cells, "题干");
        String optionA = getImportCell(cells, "选项A");
        String optionB = getImportCell(cells, "选项B");
        String optionC = getImportCell(cells, "选项C");
        String optionD = getImportCell(cells, "选项D");
        String correctAnswer = normalizeImportedCorrectAnswer(questionType, getRequiredImportCell(cells, "正确答案"));
        String analysis = getRequiredImportCell(cells, "解析");

        Question question = new Question();
        fillQuestion(question, teacherId, chapterId, questionType, difficulty, stem, optionA, optionB, optionC, optionD, correctAnswer, analysis);
        LocalDateTime now = LocalDateTime.now();
        question.setCreateTime(now);
        question.setUpdateTime(now);
        questionMapper.insert(question);
    }

    private Long resolveImportChapterId(Map<String, String> cells, Map<String, List<Chapter>> chapterMap) {
        String chapterTitle = getRequiredImportCell(cells, "章节标题");
        String normalizedChapterTitle = normalizeChapterTitle(chapterTitle);
        List<Chapter> matchedChapters = chapterMap.get(normalizedChapterTitle);
        if (matchedChapters == null || matchedChapters.isEmpty()) {
            throw new BusinessException("章节不存在：" + chapterTitle);
        }
        if (matchedChapters.size() > 1) {
            throw new BusinessException("章节标题重复，请先保证章节名称唯一：" + chapterTitle);
        }
        return matchedChapters.get(0).getId();
    }

    private String getRequiredImportCell(Map<String, String> cells, String headerName) {
        String value = getImportCell(cells, headerName);
        if (!StringUtils.hasText(value)) {
            throw new BusinessException(headerName + "不能为空");
        }
        return value;
    }

    private String getImportCell(Map<String, String> cells, String headerName) {
        String value = cells.get(headerName);
        return value == null ? "" : value.trim();
    }

    private String getImportCell(CSVRecord record, Map<String, String> headerLookup, String headerName) {
        String actualHeader = headerLookup.get(headerName);
        if (actualHeader == null) {
            return "";
        }
        String value = record.get(actualHeader);
        return value == null ? "" : value.trim();
    }

    private String normalizeImportedQuestionType(String rawQuestionType) {
        String normalized = normalizeImportToken(rawQuestionType);
        if ("single".equals(normalized) || "单选".equals(normalized) || "单选题".equals(normalized)) {
            return QUESTION_TYPE_SINGLE;
        }
        if ("judge".equals(normalized) || "判断".equals(normalized) || "判断题".equals(normalized)) {
            return QUESTION_TYPE_JUDGE;
        }
        if ("blank".equals(normalized) || "填空".equals(normalized) || "填空题".equals(normalized)) {
            return QUESTION_TYPE_BLANK;
        }
        if ("subjective".equals(normalized) || "\u4e3b\u89c2".equals(normalized) || "\u4e3b\u89c2\u9898".equals(normalized)) {
            return QUESTION_TYPE_SUBJECTIVE;
        }
        throw new BusinessException("题型只允许为SINGLE、JUDGE、BLANK、SUBJECTIVE、单选题、判断题、填空题或主观题");
    }

    private String normalizeImportedCorrectAnswer(String questionType, String rawCorrectAnswer) {
        String normalizedText = rawCorrectAnswer == null ? "" : rawCorrectAnswer.trim();
        String normalized = normalizeImportToken(rawCorrectAnswer).toUpperCase(Locale.ROOT);
        if (QUESTION_TYPE_SINGLE.equals(questionType)) {
            if (List.of("A", "B", "C", "D").contains(normalized)) {
                return normalized;
            }
            throw new BusinessException("单选题正确答案只允许填写A、B、C、D");
        }
        if (QUESTION_TYPE_BLANK.equals(questionType) || QUESTION_TYPE_SUBJECTIVE.equals(questionType)) {
            if (!StringUtils.hasText(normalizedText)) {
                throw new BusinessException(QUESTION_TYPE_SUBJECTIVE.equals(questionType)
                        ? "主观题参考答案不能为空"
                        : "填空题正确答案不能为空");
            }
            return normalizedText;
        }
        if ("A".equals(normalized) || "正确".equals(normalized)) {
            return "A";
        }
        if ("B".equals(normalized) || "错误".equals(normalized)) {
            return "B";
        }
        throw new BusinessException("判断题正确答案只允许填写A、B、正确或错误");
    }

    private String buildImportRowErrorMessage(long rowNumber, String message) {
        return "第" + rowNumber + "行：" + message;
    }

    private String toCanonicalImportHeader(String rawHeader) {
        String normalized = normalizeImportToken(rawHeader);
        return switch (normalized) {
            case "章节标题", "章节", "chaptertitle", "chaptername" -> "章节标题";
            case "题型", "questiontype" -> "题型";
            case "难度", "difficulty" -> "难度";
            case "题干", "stem" -> "题干";
            case "选项a", "optiona" -> "选项A";
            case "选项b", "optionb" -> "选项B";
            case "选项c", "optionc" -> "选项C";
            case "选项d", "optiond" -> "选项D";
            case "正确答案", "correctanswer" -> "正确答案";
            case "解析", "analysis" -> "解析";
            default -> null;
        };
    }

    private String normalizeImportToken(String value) {
        if (value == null) {
            return "";
        }
        return value.replace("\uFEFF", "")
                .replace("_", "")
                .replace(" ", "")
                .trim()
                .toLowerCase(Locale.ROOT);
    }

    private String normalizeChapterTitle(String title) {
        if (!StringUtils.hasText(title)) {
            return "";
        }
        return title.replace("\u3000", " ")
                .trim()
                .toLowerCase(Locale.ROOT);
    }

    private record ImportRowData(long rowNumber, Map<String, String> cells) {
    }

    private QuestionVO toVO(Question question) {
        return new QuestionVO(
                question.getId(),
                question.getChapterId(),
                question.getTeacherId(),
                question.getQuestionType(),
                question.getDifficulty(),
                question.getStem(),
                question.getOptionA(),
                question.getOptionB(),
                question.getOptionC(),
                question.getOptionD(),
                question.getCorrectAnswer(),
                question.getAnalysis(),
                question.getScore(),
                question.getCreateTime(),
                question.getUpdateTime()
        );
    }
}
