package com.xxx.discretelearning.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.entity.ClassInfo;
import com.xxx.discretelearning.mapper.ClassInfoMapper;
import com.xxx.discretelearning.vo.TeacherClassOptionVO;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
public class TeacherClassController {

    private final ClassInfoMapper classInfoMapper;

    public TeacherClassController(ClassInfoMapper classInfoMapper) {
        this.classInfoMapper = classInfoMapper;
    }

    @GetMapping("/api/teacher/classes/options")
    public Result<List<TeacherClassOptionVO>> options(HttpServletRequest request) {
        Long teacherId = requireTeacherId(request);
        List<TeacherClassOptionVO> options = classInfoMapper.selectList(new LambdaQueryWrapper<ClassInfo>()
                        .eq(ClassInfo::getTeacherId, teacherId)
                        .orderByDesc(ClassInfo::getCreateTime))
                .stream()
                .map(item -> new TeacherClassOptionVO(item.getId(), item.getClassName()))
                .toList();
        return Result.success(options);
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
