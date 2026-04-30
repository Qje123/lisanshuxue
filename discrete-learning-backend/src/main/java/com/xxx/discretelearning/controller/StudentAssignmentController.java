package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.StudentAssignmentSubmitRequest;
import com.xxx.discretelearning.service.AssignmentImageStorageService;
import com.xxx.discretelearning.service.StudentAssignmentService;
import com.xxx.discretelearning.vo.AssignmentImageUploadVO;
import com.xxx.discretelearning.vo.StudentAssignmentSubmissionVO;
import com.xxx.discretelearning.vo.StudentAssignmentVO;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import java.util.List;

@RestController
public class StudentAssignmentController {

    private final StudentAssignmentService studentAssignmentService;
    private final AssignmentImageStorageService assignmentImageStorageService;

    public StudentAssignmentController(StudentAssignmentService studentAssignmentService,
                                       AssignmentImageStorageService assignmentImageStorageService) {
        this.studentAssignmentService = studentAssignmentService;
        this.assignmentImageStorageService = assignmentImageStorageService;
    }

    @GetMapping("/api/student/assignments")
    public Result<List<StudentAssignmentVO>> list(HttpServletRequest httpServletRequest) {
        Long studentId = requireStudentId(httpServletRequest);
        return Result.success(studentAssignmentService.list(studentId));
    }

    @GetMapping("/api/student/assignments/{id}")
    public Result<StudentAssignmentVO> getById(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long studentId = requireStudentId(httpServletRequest);
        return Result.success(studentAssignmentService.getById(studentId, id));
    }

    @PostMapping("/api/student/assignments/{id}/submit")
    public Result<Void> submit(@PathVariable Long id,
                               @Valid @RequestBody StudentAssignmentSubmitRequest request,
                               HttpServletRequest httpServletRequest) {
        Long studentId = requireStudentId(httpServletRequest);
        studentAssignmentService.submit(studentId, id, request);
        return Result.success();
    }

    @PostMapping("/api/student/assignments/upload-image")
    public Result<AssignmentImageUploadVO> uploadImage(@RequestParam("file") MultipartFile file,
                                                       HttpServletRequest httpServletRequest) {
        requireStudentId(httpServletRequest);
        String relativeUrl = assignmentImageStorageService.storeStudentAssignmentImage(file);
        String imageUrl = ServletUriComponentsBuilder.fromCurrentContextPath()
                .path(relativeUrl)
                .toUriString();
        return Result.success(new AssignmentImageUploadVO(imageUrl));
    }

    @GetMapping("/api/student/assignments/{id}/my-submission")
    public Result<StudentAssignmentSubmissionVO> mySubmission(@PathVariable Long id,
                                                              HttpServletRequest httpServletRequest) {
        Long studentId = requireStudentId(httpServletRequest);
        return Result.success(studentAssignmentService.mySubmission(studentId, id));
    }

    private Long requireStudentId(HttpServletRequest request) {
        Object roleObj = request.getAttribute(Constants.LOGIN_USER_ROLE_ATTR);
        String role = roleObj == null ? "" : String.valueOf(roleObj);
        if (!Constants.ROLE_STUDENT.equals(role)) {
            throw new BusinessException(Constants.FORBIDDEN_CODE, "无学生权限");
        }
        Object studentIdObj = request.getAttribute(Constants.LOGIN_USER_ID_ATTR);
        if (studentIdObj == null) {
            throw new BusinessException(Constants.UNAUTHORIZED_CODE, "登录状态已失效");
        }
        return studentIdObj instanceof Long ? (Long) studentIdObj : Long.parseLong(String.valueOf(studentIdObj));
    }
}
