package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.PageResult;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.service.AdminUserService;
import com.xxx.discretelearning.vo.AdminUserVO;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/teacher/students")
public class AdminUserController {

    private final AdminUserService adminUserService;

    public AdminUserController(AdminUserService adminUserService) {
        this.adminUserService = adminUserService;
    }

    @GetMapping
    public Result<PageResult<AdminUserVO>> list(@RequestParam(required = false) String keyword,
                                                @RequestParam(required = false) Long page,
                                                @RequestParam(required = false) Long size,
                                                HttpServletRequest httpServletRequest) {
        requireTeacher(httpServletRequest);
        return Result.success(adminUserService.list(Constants.ROLE_STUDENT, keyword, page, size));
    }

    @GetMapping("/{id}")
    public Result<AdminUserVO> getById(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        requireTeacher(httpServletRequest);
        AdminUserVO user = adminUserService.getById(id);
        if (!Constants.ROLE_STUDENT.equals(user.getRole())) {
            throw new BusinessException(Constants.FORBIDDEN_CODE, "只能查看学生信息");
        }
        return Result.success(user);
    }

    private void requireTeacher(HttpServletRequest request) {
        Object roleObj = request.getAttribute(Constants.LOGIN_USER_ROLE_ATTR);
        String role = roleObj == null ? "" : String.valueOf(roleObj);
        if (!Constants.ROLE_TEACHER.equals(role)) {
            throw new BusinessException(Constants.FORBIDDEN_CODE, "无教师权限");
        }
    }
}
