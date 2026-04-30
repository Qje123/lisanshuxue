package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.PrivateMessageSendRequest;
import com.xxx.discretelearning.service.PrivateMessageService;
import com.xxx.discretelearning.vo.MessageContactVO;
import com.xxx.discretelearning.vo.MessageDetailVO;
import com.xxx.discretelearning.vo.MessageListVO;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/messages")
public class PrivateMessageController {

    private final PrivateMessageService privateMessageService;

    public PrivateMessageController(PrivateMessageService privateMessageService) {
        this.privateMessageService = privateMessageService;
    }

    @GetMapping("/contacts")
    public Result<List<MessageContactVO>> contacts(HttpServletRequest request,
                                                   @RequestParam(name = "keyword", required = false) String keyword) {
        LoginUser loginUser = requireLoginUser(request);
        return Result.success(privateMessageService.listContacts(loginUser.userId(), keyword));
    }

    @PostMapping
    public Result<Void> send(@Valid @RequestBody PrivateMessageSendRequest request,
                             HttpServletRequest httpServletRequest) {
        LoginUser loginUser = requireLoginUser(httpServletRequest);
        privateMessageService.send(loginUser.userId(), request);
        return Result.success();
    }

    @GetMapping("/inbox")
    public Result<List<MessageListVO>> inbox(HttpServletRequest request) {
        LoginUser loginUser = requireLoginUser(request);
        return Result.success(privateMessageService.listInbox(loginUser.userId()));
    }

    @GetMapping("/outbox")
    public Result<List<MessageListVO>> outbox(HttpServletRequest request) {
        LoginUser loginUser = requireLoginUser(request);
        return Result.success(privateMessageService.listOutbox(loginUser.userId()));
    }

    @GetMapping("/{id}")
    public Result<MessageDetailVO> detail(@PathVariable Long id, HttpServletRequest request) {
        LoginUser loginUser = requireLoginUser(request);
        return Result.success(privateMessageService.getDetail(loginUser.userId(), id));
    }

    @PutMapping("/{id}/read")
    public Result<Void> read(@PathVariable Long id, HttpServletRequest request) {
        LoginUser loginUser = requireLoginUser(request);
        privateMessageService.markRead(loginUser.userId(), id);
        return Result.success();
    }

    @DeleteMapping("/{id}")
    public Result<Void> delete(@PathVariable Long id, HttpServletRequest request) {
        LoginUser loginUser = requireLoginUser(request);
        privateMessageService.delete(loginUser.userId(), id);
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
