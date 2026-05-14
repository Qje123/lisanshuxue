package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.TeacherExamAnswerGradeRequest;
import com.xxx.discretelearning.service.TeacherExamResultService;
import com.xxx.discretelearning.vo.TeacherExamRecordDetailVO;
import com.xxx.discretelearning.vo.TeacherExamRecordVO;
import com.xxx.discretelearning.vo.TeacherExamStatisticsVO;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
public class TeacherExamResultController {

    private final TeacherExamResultService teacherExamResultService;

    public TeacherExamResultController(TeacherExamResultService teacherExamResultService) {
        this.teacherExamResultService = teacherExamResultService;
    }

    @GetMapping("/api/teacher/papers/{paperId}/exam-results")
    public Result<List<TeacherExamRecordVO>> listPaperExamResults(@PathVariable Long paperId,
                                                                  HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherExamResultService.listPaperExamResults(teacherId, paperId));
    }

    @GetMapping("/api/teacher/papers/{paperId}/statistics")
    public Result<TeacherExamStatisticsVO> getPaperStatistics(@PathVariable Long paperId,
                                                              HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherExamResultService.getPaperStatistics(teacherId, paperId));
    }

    @GetMapping("/api/teacher/exam-results/{recordId}")
    public Result<TeacherExamRecordDetailVO> getRecordDetail(@PathVariable Long recordId,
                                                             HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherExamResultService.getRecordDetail(teacherId, recordId));
    }

    @PutMapping("/api/teacher/exam-results/{recordId}/answers/grade")
    public Result<TeacherExamRecordDetailVO> gradeSubjectiveAnswer(@PathVariable Long recordId,
                                                                   @Valid @RequestBody TeacherExamAnswerGradeRequest request,
                                                                   HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherExamResultService.gradeSubjectiveAnswer(teacherId, recordId, request));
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
}
