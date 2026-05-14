package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.TeacherChapterCreateRequest;
import com.xxx.discretelearning.dto.TeacherChapterUpdateRequest;
import com.xxx.discretelearning.service.AssignmentImageStorageService;
import com.xxx.discretelearning.service.TeacherChapterService;
import com.xxx.discretelearning.vo.ChapterVideoUploadVO;
import com.xxx.discretelearning.vo.ChapterVO;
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
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

@RestController
@RequestMapping("/api/teacher/chapters")
public class TeacherChapterController {

    private final TeacherChapterService teacherChapterService;
    private final AssignmentImageStorageService assignmentImageStorageService;

    public TeacherChapterController(TeacherChapterService teacherChapterService,
                                    AssignmentImageStorageService assignmentImageStorageService) {
        this.teacherChapterService = teacherChapterService;
        this.assignmentImageStorageService = assignmentImageStorageService;
    }

    @PostMapping
    public Result<ChapterVO> create(@Valid @RequestBody TeacherChapterCreateRequest request,
                                    HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherChapterService.create(teacherId, request));
    }

    @PutMapping("/{id}")
    public Result<Void> update(@PathVariable Long id,
                               @Valid @RequestBody TeacherChapterUpdateRequest request,
                               HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        teacherChapterService.update(teacherId, id, request);
        return Result.success();
    }

    @DeleteMapping("/{id}")
    public Result<Void> delete(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        teacherChapterService.delete(teacherId, id);
        return Result.success();
    }

    @GetMapping
    public Result<List<ChapterVO>> list(@RequestParam(required = false) String keyword,
                                        HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherChapterService.list(teacherId, keyword));
    }

    @GetMapping("/{id}")
    public Result<ChapterVO> getById(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(teacherChapterService.getById(teacherId, id));
    }

    @PostMapping("/upload-video")
    public Result<ChapterVideoUploadVO> uploadVideo(@RequestParam("file") MultipartFile file,
                                                    HttpServletRequest httpServletRequest) {
        requireTeacherId(httpServletRequest);
        String videoUrl = assignmentImageStorageService.storeChapterVideo(file);
        return Result.success(new ChapterVideoUploadVO(videoUrl));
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
