package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.ForumPostCreateRequest;
import com.xxx.discretelearning.dto.ForumReplyCreateRequest;
import com.xxx.discretelearning.service.ForumService;
import com.xxx.discretelearning.vo.ForumPostDetailVO;
import com.xxx.discretelearning.vo.ForumPostListVO;
import com.xxx.discretelearning.vo.ForumReplyVO;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/forum")
public class ForumController {

    private final ForumService forumService;

    public ForumController(ForumService forumService) {
        this.forumService = forumService;
    }

    @PostMapping("/posts")
    public Result<Void> createPost(@Valid @RequestBody ForumPostCreateRequest request,
                                   HttpServletRequest httpServletRequest) {
        LoginUser loginUser = requireLoginUser(httpServletRequest);
        forumService.createPost(loginUser.userId(), request);
        return Result.success();
    }

    @GetMapping("/posts")
    public Result<List<ForumPostListVO>> listPosts(@RequestParam(required = false) String postType) {
        return Result.success(forumService.listPosts(postType));
    }

    @GetMapping("/posts/{id}")
    public Result<ForumPostDetailVO> getPostDetail(@PathVariable Long id) {
        return Result.success(forumService.getPostDetail(id));
    }

    @DeleteMapping("/posts/{id}")
    public Result<Void> deletePost(@PathVariable Long id, HttpServletRequest httpServletRequest) {
        LoginUser loginUser = requireLoginUser(httpServletRequest);
        forumService.deletePost(loginUser.userId(), loginUser.role(), id);
        return Result.success();
    }

    @PostMapping("/posts/{postId}/replies")
    public Result<Void> createReply(@PathVariable Long postId,
                                    @Valid @RequestBody ForumReplyCreateRequest request,
                                    HttpServletRequest httpServletRequest) {
        LoginUser loginUser = requireLoginUser(httpServletRequest);
        forumService.createReply(loginUser.userId(), postId, request);
        return Result.success();
    }

    @GetMapping("/posts/{postId}/replies")
    public Result<List<ForumReplyVO>> listReplies(@PathVariable Long postId) {
        return Result.success(forumService.listReplies(postId));
    }

    @DeleteMapping("/replies/{replyId}")
    public Result<Void> deleteReply(@PathVariable Long replyId, HttpServletRequest httpServletRequest) {
        LoginUser loginUser = requireLoginUser(httpServletRequest);
        forumService.deleteReply(loginUser.userId(), loginUser.role(), replyId);
        return Result.success();
    }

    private LoginUser requireLoginUser(HttpServletRequest request) {
        Object userIdObj = request.getAttribute(Constants.LOGIN_USER_ID_ATTR);
        Object roleObj = request.getAttribute(Constants.LOGIN_USER_ROLE_ATTR);
        if (userIdObj == null || roleObj == null) {
            throw new BusinessException(Constants.UNAUTHORIZED_CODE, "登录状态已失效");
        }
        Long userId = userIdObj instanceof Long ? (Long) userIdObj : Long.parseLong(String.valueOf(userIdObj));
        String role = String.valueOf(roleObj);
        return new LoginUser(userId, role);
    }

    private record LoginUser(Long userId, String role) {
    }
}
