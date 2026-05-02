package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.service.StudentChapterService;
import com.xxx.discretelearning.vo.ChapterVO;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/student/chapters")
public class StudentChapterController {

    private final StudentChapterService studentChapterService;

    public StudentChapterController(StudentChapterService studentChapterService) {
        this.studentChapterService = studentChapterService;
    }

    @GetMapping
    public Result<List<ChapterVO>> list(@RequestParam(required = false) String keyword,
                                        HttpServletRequest httpServletRequest) {
        assertStudent(httpServletRequest);
        return Result.success(studentChapterService.list(getLoginUserId(httpServletRequest), keyword));
    }

    @GetMapping("/{id}")
    public Result<ChapterVO> getById(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        assertStudent(httpServletRequest);
        return Result.success(studentChapterService.getById(getLoginUserId(httpServletRequest), id));
    }

    private Long getLoginUserId(HttpServletRequest request) {
        Object userIdObj = request.getAttribute(Constants.LOGIN_USER_ID_ATTR);
        if (userIdObj == null) {
            throw new BusinessException(Constants.UNAUTHORIZED_CODE, "登录状态已失效");
        }
        return userIdObj instanceof Long ? (Long) userIdObj : Long.parseLong(String.valueOf(userIdObj));
    }

    private void assertStudent(HttpServletRequest request) {
        Object roleObj = request.getAttribute(Constants.LOGIN_USER_ROLE_ATTR);
        String role = roleObj == null ? "" : String.valueOf(roleObj);
        if (!Constants.ROLE_STUDENT.equals(role)) {
            throw new BusinessException(Constants.FORBIDDEN_CODE, "无学生权限");
        }
    }
}
