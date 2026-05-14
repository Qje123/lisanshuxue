package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.StudentExamSubmitRequest;
import com.xxx.discretelearning.service.AssignmentImageStorageService;
import com.xxx.discretelearning.service.StudentExamService;
import com.xxx.discretelearning.vo.AssignmentImageUploadVO;
import com.xxx.discretelearning.vo.StudentExamRecordDetailVO;
import com.xxx.discretelearning.vo.StudentExamRecordVO;
import com.xxx.discretelearning.vo.StudentExamSubmitVO;
import com.xxx.discretelearning.vo.StudentPaperDetailVO;
import com.xxx.discretelearning.vo.StudentPaperVO;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

@RestController
public class StudentExamController {

    private final StudentExamService studentExamService;
    private final AssignmentImageStorageService assignmentImageStorageService;

    public StudentExamController(StudentExamService studentExamService,
                                 AssignmentImageStorageService assignmentImageStorageService) {
        this.studentExamService = studentExamService;
        this.assignmentImageStorageService = assignmentImageStorageService;
    }

    @GetMapping("/api/student/papers")
    public Result<List<StudentPaperVO>> listPapers(HttpServletRequest httpServletRequest) {
        Long studentId = requireStudentId(httpServletRequest);
        return Result.success(studentExamService.listAvailablePapers(studentId));
    }

    @GetMapping("/api/student/papers/{paperId}")
    public Result<StudentPaperDetailVO> getPaperDetail(@PathVariable Long paperId,
                                                       HttpServletRequest httpServletRequest) {
        Long studentId = requireStudentId(httpServletRequest);
        return Result.success(studentExamService.getPaperDetail(studentId, paperId));
    }

    @PostMapping("/api/student/exams/submit")
    public Result<StudentExamSubmitVO> submit(@Valid @RequestBody StudentExamSubmitRequest request,
                                              HttpServletRequest httpServletRequest) {
        Long studentId = requireStudentId(httpServletRequest);
        return Result.success(studentExamService.submitExam(studentId, request));
    }

    @PostMapping("/api/student/exams/upload-image")
    public Result<AssignmentImageUploadVO> uploadImage(@RequestParam("file") MultipartFile file,
                                                       HttpServletRequest httpServletRequest) {
        requireStudentId(httpServletRequest);
        String imageUrl = assignmentImageStorageService.storeStudentExamImage(file);
        return Result.success(new AssignmentImageUploadVO(imageUrl));
    }

    @GetMapping("/api/student/exams/records")
    public Result<List<StudentExamRecordVO>> listRecords(HttpServletRequest httpServletRequest) {
        Long studentId = requireStudentId(httpServletRequest);
        return Result.success(studentExamService.listMyRecords(studentId));
    }

    @GetMapping("/api/student/exams/records/{recordId}")
    public Result<StudentExamRecordDetailVO> getRecordDetail(@PathVariable Long recordId,
                                                             HttpServletRequest httpServletRequest) {
        Long studentId = requireStudentId(httpServletRequest);
        return Result.success(studentExamService.getMyRecordDetail(studentId, recordId));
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
