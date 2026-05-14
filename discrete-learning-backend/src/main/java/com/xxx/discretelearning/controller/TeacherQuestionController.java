package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.TeacherQuestionCreateRequest;
import com.xxx.discretelearning.dto.TeacherQuestionUpdateRequest;
import com.xxx.discretelearning.service.QuestionService;
import com.xxx.discretelearning.vo.QuestionImportResultVO;
import com.xxx.discretelearning.vo.QuestionVO;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.apache.poi.ss.usermodel.Row;
import org.apache.poi.ss.usermodel.Sheet;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.net.URLEncoder;
import java.util.List;

@RestController
@RequestMapping("/api/teacher/questions")
public class TeacherQuestionController {

    private final QuestionService questionService;

    public TeacherQuestionController(QuestionService questionService) {
        this.questionService = questionService;
    }

    @PostMapping
    public Result<QuestionVO> create(@Valid @RequestBody TeacherQuestionCreateRequest request,
                                     HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(questionService.create(teacherId, request));
    }

    @PutMapping("/{id}")
    public Result<Void> update(@PathVariable Long id,
                               @Valid @RequestBody TeacherQuestionUpdateRequest request,
                               HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        questionService.update(teacherId, id, request);
        return Result.success();
    }

    @DeleteMapping("/{id}")
    public Result<Void> delete(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        questionService.delete(teacherId, id);
        return Result.success();
    }

    @GetMapping
    public Result<List<QuestionVO>> list(@RequestParam(required = false) Long chapterId,
                                         @RequestParam(required = false) String questionType,
                                         @RequestParam(required = false) String difficulty,
                                         @RequestParam(required = false) String keyword,
                                         HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(questionService.list(teacherId, chapterId, questionType, difficulty, keyword));
    }

    @GetMapping("/{id}")
    public Result<QuestionVO> getById(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(questionService.getById(teacherId, id));
    }

    @GetMapping("/import-template")
    public ResponseEntity<byte[]> downloadImportTemplate(@RequestParam(defaultValue = "csv") String format,
                                                         HttpServletRequest httpServletRequest) {
        requireTeacherId(httpServletRequest);
        String normalizedFormat = format == null ? "csv" : format.trim().toLowerCase();
        if ("xlsx".equals(normalizedFormat)) {
            return ResponseEntity.ok()
                    .header(HttpHeaders.CONTENT_DISPOSITION, buildAttachmentHeader("题库批量导入模板.xlsx"))
                    .contentType(MediaType.parseMediaType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"))
                    .body(buildXlsxTemplate());
        }
        return ResponseEntity.ok()
                .header(HttpHeaders.CONTENT_DISPOSITION, buildAttachmentHeader("题库批量导入模板.csv"))
                .contentType(new MediaType("text", "csv", StandardCharsets.UTF_8))
                .body(buildCsvTemplate());
    }

    @PostMapping("/import")
    public Result<QuestionImportResultVO> importCsv(@RequestParam("file") MultipartFile file,
                                                    HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(questionService.importCsv(teacherId, file));
    }

    private Long requireTeacherId(HttpServletRequest request) {
        Object roleObj = request.getAttribute(Constants.LOGIN_USER_ROLE_ATTR);
        String role = roleObj == null ? "" : String.valueOf(roleObj);
        if (!Constants.ROLE_TEACHER.equals(role)) {
            throw new BusinessException(Constants.FORBIDDEN_CODE, "无教师权限");
        }
        Object teacherIdObj = request.getAttribute(Constants.LOGIN_USER_ID_ATTR);
        if (teacherIdObj == null) {
            throw new BusinessException(Constants.UNAUTHORIZED_CODE, "登录状态已失效");
        }
        return teacherIdObj instanceof Long ? (Long) teacherIdObj : Long.parseLong(String.valueOf(teacherIdObj));
    }

    private byte[] buildCsvTemplate() {
        String csvContent = String.join("\n",
                "章节标题,题型,难度,题干,选项A,选项B,选项C,选项D,正确答案,解析",
                "命题逻辑,SINGLE,EASY,离散数学中命题逻辑研究的对象是什么？,命题,集合,函数,矩阵,A,命题逻辑主要研究命题及其关系",
                "集合与关系,JUDGE,MEDIUM,空集是任何集合的子集吗？,正确,错误,,,A,空集是任意集合的子集",
                "集合与关系,BLANK,HARD,集合A与集合B的并集通常记作____。,,,,,A∪B,集合并运算表示属于A或属于B的全部元素",
                "图论基础图论基础,SUBJECTIVE,HARD,请证明树中任意两个顶点之间存在唯一简单路径。,,,,,可从连通性和无回路两个方面进行证明,教师可根据路径存在性与唯一性两个方面批改"
        );
        return ("\uFEFF" + csvContent).getBytes(StandardCharsets.UTF_8);
    }

    private byte[] buildXlsxTemplate() {
        try (XSSFWorkbook workbook = new XSSFWorkbook();
             ByteArrayOutputStream outputStream = new ByteArrayOutputStream()) {
            Sheet sheet = workbook.createSheet("题库导入模板");
            String[] headers = {"章节标题", "题型", "难度", "题干", "选项A", "选项B", "选项C", "选项D", "正确答案", "解析"};
            String[][] rows = {
                    {"命题逻辑", "SINGLE", "EASY", "离散数学中命题逻辑研究的对象是什么？", "命题", "集合", "函数", "矩阵", "A", "命题逻辑主要研究命题及其关系"},
                    {"集合与关系", "JUDGE", "MEDIUM", "空集是任何集合的子集吗？", "正确", "错误", "", "", "A", "空集是任意集合的子集"},
                    {"集合与关系", "BLANK", "HARD", "集合A与集合B的并集通常记作____。", "", "", "", "", "A∪B", "集合并运算表示属于A或属于B的全部元素"},
                    {"图论基础图论基础", "SUBJECTIVE", "HARD", "请证明树中任意两个顶点之间存在唯一简单路径。", "", "", "", "", "可从连通性和无回路两个方面进行证明", "教师可根据路径存在性与唯一性两个方面批改"}
            };

            Row headerRow = sheet.createRow(0);
            for (int index = 0; index < headers.length; index++) {
                headerRow.createCell(index).setCellValue(headers[index]);
            }

            for (int rowIndex = 0; rowIndex < rows.length; rowIndex++) {
                Row dataRow = sheet.createRow(rowIndex + 1);
                for (int cellIndex = 0; cellIndex < rows[rowIndex].length; cellIndex++) {
                    dataRow.createCell(cellIndex).setCellValue(rows[rowIndex][cellIndex]);
                }
            }

            for (int index = 0; index < headers.length; index++) {
                sheet.autoSizeColumn(index);
            }
            workbook.write(outputStream);
            return outputStream.toByteArray();
        } catch (IOException ex) {
            throw new BusinessException("生成Excel模板失败");
        }
    }

    private String buildAttachmentHeader(String fileName) {
        String encodedFileName = URLEncoder.encode(fileName, StandardCharsets.UTF_8).replace("+", "%20");
        return "attachment; filename*=UTF-8''" + encodedFileName;
    }
}
