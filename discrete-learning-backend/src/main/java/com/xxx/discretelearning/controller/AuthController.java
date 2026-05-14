package com.xxx.discretelearning.controller;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.dto.ChangePasswordRequest;
import com.xxx.discretelearning.dto.LoginRequest;
import com.xxx.discretelearning.dto.RegisterRequest;
import com.xxx.discretelearning.dto.UpdateProfileRequest;
import com.xxx.discretelearning.service.AssignmentImageStorageService;
import com.xxx.discretelearning.service.AuthService;
import com.xxx.discretelearning.vo.LoginVO;
import com.xxx.discretelearning.vo.RegisterVO;
import com.xxx.discretelearning.vo.TeacherClassOptionVO;
import com.xxx.discretelearning.vo.UserMeVO;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final AuthService authService;
    private final AssignmentImageStorageService assignmentImageStorageService;

    public AuthController(AuthService authService,
                          AssignmentImageStorageService assignmentImageStorageService) {
        this.authService = authService;
        this.assignmentImageStorageService = assignmentImageStorageService;
    }

    @PostMapping("/login")
    public Result<LoginVO> login(@Valid @RequestBody LoginRequest request) {
        return Result.success(authService.login(request));
    }

    @PostMapping("/register")
    public Result<RegisterVO> register(@Valid @RequestBody RegisterRequest request) {
        return Result.success(authService.register(request));
    }

    @GetMapping("/register/classes")
    public Result<List<TeacherClassOptionVO>> registerClasses() {
        return Result.success(authService.listRegisterClasses());
    }

    @GetMapping("/me")
    public Result<UserMeVO> me(HttpServletRequest request) {
        return Result.success(authService.me(getLoginUserId(request)));
    }

    @PutMapping("/me")
    public Result<UserMeVO> updateProfile(HttpServletRequest request, @Valid @RequestBody UpdateProfileRequest updateProfileRequest) {
        return Result.success(authService.updateProfile(getLoginUserId(request), updateProfileRequest));
    }

    @PostMapping("/avatar")
    public Result<UserMeVO> uploadAvatar(HttpServletRequest request, @RequestParam("file") MultipartFile file) {
        String avatarUrl = assignmentImageStorageService.storeUserAvatar(file);
        return Result.success(authService.updateAvatar(getLoginUserId(request), avatarUrl));
    }

    @PutMapping("/password")
    public Result<Void> changePassword(HttpServletRequest request, @Valid @RequestBody ChangePasswordRequest changePasswordRequest) {
        authService.changePassword(getLoginUserId(request), changePasswordRequest);
        return Result.success();
    }

    private Long getLoginUserId(HttpServletRequest request) {
        Object userIdObj = request.getAttribute(Constants.LOGIN_USER_ID_ATTR);
        return userIdObj instanceof Long ? (Long) userIdObj : Long.parseLong(String.valueOf(userIdObj));
    }
}
