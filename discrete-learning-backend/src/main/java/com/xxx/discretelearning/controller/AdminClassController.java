package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.PageResult;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.AdminClassCreateRequest;
import com.xxx.discretelearning.dto.AdminClassUpdateRequest;
import com.xxx.discretelearning.service.AdminClassService;
import com.xxx.discretelearning.service.TeacherLearningProgressService;
import com.xxx.discretelearning.vo.AdminClassVO;
import com.xxx.discretelearning.vo.ClassMemberVO;
import com.xxx.discretelearning.vo.TeacherClassLearningProgressVO;
import com.xxx.discretelearning.vo.TeacherStudentLearningProgressVO;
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
@RequestMapping("/api/teacher/classes")
public class AdminClassController {

    private final AdminClassService adminClassService;
    private final TeacherLearningProgressService teacherLearningProgressService;

    public AdminClassController(AdminClassService adminClassService,
                                TeacherLearningProgressService teacherLearningProgressService) {
        this.adminClassService = adminClassService;
        this.teacherLearningProgressService = teacherLearningProgressService;
    }

    @PostMapping
    public Result<AdminClassVO> create(@Valid @RequestBody AdminClassCreateRequest request,
                                       HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(adminClassService.create(teacherId, request));
    }

    @PutMapping("/{id}")
    public Result<Void> update(@PathVariable Long id,
                               @Valid @RequestBody AdminClassUpdateRequest request,
                               HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        adminClassService.update(teacherId, id, request);
        return Result.success();
    }

    @GetMapping
    public Result<PageResult<AdminClassVO>> list(@RequestParam(required = false) String keyword,
                                                 @RequestParam(required = false) Long page,
                                                 @RequestParam(required = false) Long size,
                                                 HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(adminClassService.list(teacherId, keyword, page, size));
    }

    @GetMapping("/{id}")
    public Result<AdminClassVO> getById(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(adminClassService.getById(teacherId, id));
    }

    @DeleteMapping("/{id}")
    public Result<Void> delete(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        adminClassService.delete(teacherId, id);
        return Result.success();
    }

    @PostMapping("/{classId}/students/{studentId}")
    public Result<Void> addStudent(@PathVariable Long classId,
                                   @PathVariable Long studentId,
                                   HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        adminClassService.addStudent(teacherId, classId, studentId);
        return Result.success();
    }

    @DeleteMapping("/{classId}/students/{studentId}")
    public Result<Void> removeStudent(@PathVariable Long classId,
                                      @PathVariable Long studentId,
                                      HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        adminClassService.removeStudent(teacherId, classId, studentId);
        return Result.success();
    }

    @GetMapping("/{classId}/members")
    public Result<List<ClassMemberVO>> members(@PathVariable Long classId, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(adminClassService.members(teacherId, classId));
    }

    @GetMapping("/{classId}/learning-progress")
    public Result<TeacherClassLearningProgressVO> classLearningProgress(@PathVariable Long classId,
                                                                       HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherLearningProgressService.getClassProgress(teacherId, classId));
    }

    @GetMapping("/students/{studentId}/learning-progress")
    public Result<TeacherStudentLearningProgressVO> studentLearningProgress(@PathVariable Long studentId,
                                                                           HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherLearningProgressService.getStudentProgress(teacherId, studentId));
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
