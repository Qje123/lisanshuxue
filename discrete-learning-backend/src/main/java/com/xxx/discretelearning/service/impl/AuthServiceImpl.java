package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.ChangePasswordRequest;
import com.xxx.discretelearning.dto.LoginRequest;
import com.xxx.discretelearning.dto.RegisterRequest;
import com.xxx.discretelearning.dto.UpdateProfileRequest;
import com.xxx.discretelearning.entity.ClassInfo;
import com.xxx.discretelearning.entity.SysUser;
import com.xxx.discretelearning.mapper.ClassInfoMapper;
import com.xxx.discretelearning.mapper.SysUserMapper;
import com.xxx.discretelearning.service.AuthService;
import com.xxx.discretelearning.utils.JwtUtils;
import com.xxx.discretelearning.vo.LoginVO;
import com.xxx.discretelearning.vo.RegisterVO;
import com.xxx.discretelearning.vo.TeacherClassOptionVO;
import com.xxx.discretelearning.vo.UserMeVO;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

@Service
public class AuthServiceImpl implements AuthService {

    private final SysUserMapper sysUserMapper;
    private final ClassInfoMapper classInfoMapper;
    private final JwtUtils jwtUtils;
    private final PasswordEncoder passwordEncoder;
    private final String teacherInviteCode;

    public AuthServiceImpl(SysUserMapper sysUserMapper,
                           ClassInfoMapper classInfoMapper,
                           JwtUtils jwtUtils,
                           PasswordEncoder passwordEncoder,
                           @Value("${app.teacher.invite-code:TEACHER2026}") String teacherInviteCode) {
        this.sysUserMapper = sysUserMapper;
        this.classInfoMapper = classInfoMapper;
        this.jwtUtils = jwtUtils;
        this.passwordEncoder = passwordEncoder;
        this.teacherInviteCode = teacherInviteCode;
    }

    @Override
    public LoginVO login(LoginRequest request) {
        SysUser user = sysUserMapper.selectOne(new LambdaQueryWrapper<SysUser>()
                .eq(SysUser::getUsername, request.getUsername())
                .last("LIMIT 1"));
        boolean passwordValid = user != null
                && (passwordEncoder.matches(request.getPassword(), user.getPassword())
                || request.getPassword().equals(user.getPassword()));
        if (!passwordValid) {
            throw new BusinessException(Constants.UNAUTHORIZED_CODE, "用户名或密码错误");
        }
        String token = jwtUtils.generateToken(user.getId(), user.getRole());
        return new LoginVO(token, user.getId(), user.getUsername(), user.getRealName(), user.getNickname(), user.getRole(), user.getAvatarUrl());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public RegisterVO register(RegisterRequest request) {
        Long exists = sysUserMapper.selectCount(new LambdaQueryWrapper<SysUser>()
                .eq(SysUser::getUsername, request.getUsername()));
        if (exists != null && exists > 0) {
            throw new BusinessException("用户名已存在");
        }

        LocalDateTime now = LocalDateTime.now();
        SysUser user = new SysUser();
        user.setUsername(request.getUsername());
        user.setPassword(passwordEncoder.encode(request.getPassword()));
        user.setRealName(request.getRealName());
        user.setPhone(normalizeOptionalValue(request.getPhone()));
        user.setEmail(normalizeOptionalValue(request.getEmail()));
        user.setCreateTime(now);

        String role = normalizeRole(request.getRole());
        if (Constants.ROLE_TEACHER.equals(role)) {
            validateTeacherInviteCode(request.getTeacherInviteCode());
            user.setRole(Constants.ROLE_TEACHER);
            user.setClassId(null);
            user.setClassJoinTime(null);
        } else {
            if (request.getClassId() == null) {
                throw new BusinessException("classId不能为空");
            }
            ClassInfo classInfo = classInfoMapper.selectById(request.getClassId());
            if (classInfo == null) {
                throw new BusinessException("所选班级不存在");
            }
            user.setRole(Constants.ROLE_STUDENT);
            user.setClassId(classInfo.getId());
            user.setClassJoinTime(now);
        }

        sysUserMapper.insert(user);

        return new RegisterVO(user.getId(), user.getUsername(), user.getRealName(), user.getRole());
    }

    @Override
    public List<TeacherClassOptionVO> listRegisterClasses() {
        return classInfoMapper.selectList(new LambdaQueryWrapper<ClassInfo>()
                        .orderByAsc(ClassInfo::getClassName)
                        .orderByDesc(ClassInfo::getCreateTime))
                .stream()
                .map(item -> new TeacherClassOptionVO(item.getId(), item.getClassName()))
                .toList();
    }

    @Override
    public UserMeVO me(Long userId) {
        SysUser user = sysUserMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(Constants.UNAUTHORIZED_CODE, "用户不存在或登录状态失效");
        }
        return toUserMeVO(user);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public UserMeVO updateProfile(Long userId, UpdateProfileRequest request) {
        SysUser user = sysUserMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(Constants.UNAUTHORIZED_CODE, "用户不存在或登录状态失效");
        }

        String realName = request.getRealName() == null ? "" : request.getRealName().trim();
        if (realName.isEmpty()) {
            throw new BusinessException("姓名不能为空");
        }

        String phone = request.getPhone() == null ? "" : request.getPhone().trim();
        String email = request.getEmail() == null ? "" : request.getEmail().trim();
        String nickname = request.getNickname() == null ? "" : request.getNickname().trim();
        user.setRealName(realName);
        user.setNickname(nickname.isEmpty() ? null : nickname);
        user.setPhone(phone.isEmpty() ? null : phone);
        user.setEmail(email.isEmpty() ? null : email);
        sysUserMapper.updateById(user);
        return toUserMeVO(user);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public UserMeVO updateAvatar(Long userId, String avatarUrl) {
        SysUser user = sysUserMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(Constants.UNAUTHORIZED_CODE, "用户不存在或登录状态失效");
        }
        user.setAvatarUrl(normalizeOptionalValue(avatarUrl));
        sysUserMapper.updateById(user);
        return toUserMeVO(user);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void changePassword(Long userId, ChangePasswordRequest request) {
        SysUser user = sysUserMapper.selectById(userId);
        if (user == null) {
            throw new BusinessException(Constants.UNAUTHORIZED_CODE, "用户不存在或登录状态失效");
        }
        boolean oldPasswordValid = passwordEncoder.matches(request.getOldPassword(), user.getPassword())
                || request.getOldPassword().equals(user.getPassword());
        if (!oldPasswordValid) {
            throw new BusinessException(Constants.UNAUTHORIZED_CODE, "原密码错误");
        }
        if (request.getOldPassword().equals(request.getNewPassword())) {
            throw new BusinessException("新密码不能与原密码相同");
        }
        user.setPassword(passwordEncoder.encode(request.getNewPassword()));
        sysUserMapper.updateById(user);
    }

    private String normalizeOptionalValue(String value) {
        if (value == null) {
            return null;
        }
        String normalized = value.trim();
        return normalized.isEmpty() ? null : normalized;
    }

    private String normalizeRole(String role) {
        String normalized = normalizeOptionalValue(role);
        return normalized == null ? Constants.ROLE_STUDENT : normalized;
    }

    private void validateTeacherInviteCode(String inviteCode) {
        String normalizedInviteCode = normalizeOptionalValue(inviteCode);
        if (teacherInviteCode == null || teacherInviteCode.isBlank()
                || !teacherInviteCode.equals(normalizedInviteCode)) {
            throw new BusinessException("教师邀请码错误");
        }
    }

    private UserMeVO toUserMeVO(SysUser user) {
        return new UserMeVO(
                user.getId(),
                user.getUsername(),
                user.getRealName(),
                user.getNickname(),
                user.getRole(),
                user.getPhone(),
                user.getEmail(),
                user.getAvatarUrl());
    }
}
