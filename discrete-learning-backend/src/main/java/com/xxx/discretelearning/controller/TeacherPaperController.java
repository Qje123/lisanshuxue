package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.TeacherPaperCreateRequest;
import com.xxx.discretelearning.dto.TeacherPaperQuestionsSaveRequest;
import com.xxx.discretelearning.dto.TeacherPaperUpdateRequest;
import com.xxx.discretelearning.service.PaperService;
import com.xxx.discretelearning.vo.PaperDetailVO;
import com.xxx.discretelearning.vo.PaperQuestionVO;
import com.xxx.discretelearning.vo.PaperVO;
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
@RequestMapping("/api/teacher/papers")
public class TeacherPaperController {

    private final PaperService paperService;

    public TeacherPaperController(PaperService paperService) {
        this.paperService = paperService;
    }

    @PostMapping
    public Result<List<PaperVO>> create(@Valid @RequestBody TeacherPaperCreateRequest request,
                                        HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(paperService.create(teacherId, request));
    }

    @PutMapping("/{id}")
    public Result<Void> update(@PathVariable Long id,
                               @Valid @RequestBody TeacherPaperUpdateRequest request,
                               HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        paperService.update(teacherId, id, request);
        return Result.success();
    }

    @GetMapping
    public Result<List<PaperVO>> list(@RequestParam(required = false) Long classId,
                                      @RequestParam(required = false) String status,
                                      @RequestParam(required = false) String keyword,
                                      HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(paperService.list(teacherId, classId, status, keyword));
    }

    @GetMapping("/{id}")
    public Result<PaperDetailVO> getById(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(paperService.getById(teacherId, id));
    }

    @DeleteMapping("/{id}")
    public Result<Void> delete(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        paperService.delete(teacherId, id);
        return Result.success();
    }

    @PutMapping("/{id}/questions")
    public Result<Void> saveQuestions(@PathVariable Long id,
                                      @Valid @RequestBody TeacherPaperQuestionsSaveRequest request,
                                      HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        paperService.saveQuestions(teacherId, id, request);
        return Result.success();
    }

    @GetMapping("/{id}/questions")
    public Result<List<PaperQuestionVO>> listQuestions(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(paperService.listQuestions(teacherId, id));
    }

    @PutMapping("/{id}/sync-batch")
    public Result<Integer> syncBatch(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(paperService.syncQuestionsToBatch(teacherId, id));
    }

    @PutMapping("/{id}/sync-and-publish-batch")
    public Result<Integer> syncAndPublishBatch(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        return Result.success(paperService.syncQuestionsAndPublishBatch(teacherId, id));
    }

    @PutMapping("/{id}/publish")
    public Result<Void> publish(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        paperService.publish(teacherId, id);
        return Result.success();
    }

    @PutMapping("/{id}/withdraw")
    public Result<Void> withdraw(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        paperService.withdraw(teacherId, id);
        return Result.success();
    }

    @PutMapping("/{id}/cancel")
    public Result<Void> cancel(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        Long teacherId = requireTeacherId(httpServletRequest);
        paperService.cancel(teacherId, id);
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
