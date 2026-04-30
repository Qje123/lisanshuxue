package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.TeacherAssignmentCreateRequest;
import com.xxx.discretelearning.dto.TeacherAssignmentGradeRequest;
import com.xxx.discretelearning.dto.TeacherAssignmentUpdateRequest;
import com.xxx.discretelearning.service.TeacherAssignmentService;
import com.xxx.discretelearning.vo.TeacherAssignmentSubmissionDetailVO;
import com.xxx.discretelearning.vo.TeacherAssignmentSubmissionVO;
import com.xxx.discretelearning.vo.TeacherAssignmentVO;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
public class TeacherAssignmentController {

    private final TeacherAssignmentService teacherAssignmentService;

    public TeacherAssignmentController(TeacherAssignmentService teacherAssignmentService) {
        this.teacherAssignmentService = teacherAssignmentService;
    }

    @PostMapping("/api/teacher/assignments")
    public Result<TeacherAssignmentVO> create(@Valid @RequestBody TeacherAssignmentCreateRequest request,
                                              HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherAssignmentService.create(teacherId, request));
    }

    @PutMapping("/api/teacher/assignments/{id}")
    public Result<Void> update(@PathVariable Long id,
                               @Valid @RequestBody TeacherAssignmentUpdateRequest request,
                               HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        teacherAssignmentService.update(teacherId, id, request);
        return Result.success();
    }

    @DeleteMapping("/api/teacher/assignments/{id}")
    public Result<Void> delete(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        teacherAssignmentService.delete(teacherId, id);
        return Result.success();
    }

    @GetMapping("/api/teacher/assignments")
    public Result<List<TeacherAssignmentVO>> list(@RequestParam(required = false) Long classId,
                                                  @RequestParam(required = false) Long chapterId,
                                                  @RequestParam(required = false) String keyword,
                                                  HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherAssignmentService.list(teacherId, classId, chapterId, keyword));
    }

    @GetMapping("/api/teacher/assignments/{id}")
    public Result<TeacherAssignmentVO> getById(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherAssignmentService.getById(teacherId, id));
    }

    @GetMapping("/api/teacher/assignments/{id}/submissions")
    public Result<List<TeacherAssignmentSubmissionVO>> submissions(@PathVariable Long id,
                                                                   HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherAssignmentService.submissions(teacherId, id));
    }

    @GetMapping("/api/teacher/assignment-submissions/{submissionId}")
    public Result<TeacherAssignmentSubmissionDetailVO> submissionDetail(@PathVariable Long submissionId,
                                                                        HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherAssignmentService.submissionDetail(teacherId, submissionId));
    }

    @PutMapping("/api/teacher/assignment-submissions/{submissionId}/grade")
    public Result<Void> grade(@PathVariable Long submissionId,
                              @Valid @RequestBody TeacherAssignmentGradeRequest request,
                              HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        teacherAssignmentService.grade(teacherId, submissionId, request);
        return Result.success();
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
