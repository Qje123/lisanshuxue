package com.xxx.discretelearning.service;

import com.xxx.discretelearning.dto.ChangePasswordRequest;
import com.xxx.discretelearning.dto.LoginRequest;
import com.xxx.discretelearning.dto.RegisterRequest;
import com.xxx.discretelearning.dto.UpdateProfileRequest;
import com.xxx.discretelearning.vo.LoginVO;
import com.xxx.discretelearning.vo.RegisterVO;
import com.xxx.discretelearning.vo.TeacherClassOptionVO;
import com.xxx.discretelearning.vo.UserMeVO;

import java.util.List;

public interface AuthService {

    LoginVO login(LoginRequest request);

    RegisterVO register(RegisterRequest request);

    List<TeacherClassOptionVO> listRegisterClasses();

    UserMeVO me(Long userId);

    UserMeVO updateProfile(Long userId, UpdateProfileRequest request);

    UserMeVO updateAvatar(Long userId, String avatarUrl);

    void changePassword(Long userId, ChangePasswordRequest request);
}
