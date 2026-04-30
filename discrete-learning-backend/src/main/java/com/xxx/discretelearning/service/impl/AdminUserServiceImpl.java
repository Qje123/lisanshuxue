package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.xxx.discretelearning.common.PageResult;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.AdminUserCreateRequest;
import com.xxx.discretelearning.dto.AdminUserUpdateRequest;
import com.xxx.discretelearning.entity.SysUser;
import com.xxx.discretelearning.mapper.SysUserMapper;
import com.xxx.discretelearning.service.AdminUserService;
import com.xxx.discretelearning.vo.AdminUserVO;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.time.LocalDateTime;
import java.util.List;

@Service
public class AdminUserServiceImpl implements AdminUserService {

    private final SysUserMapper sysUserMapper;
    private final PasswordEncoder passwordEncoder;

    public AdminUserServiceImpl(SysUserMapper sysUserMapper, PasswordEncoder passwordEncoder) {
        this.sysUserMapper = sysUserMapper;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public AdminUserVO create(AdminUserCreateRequest request) {
        Long exists = sysUserMapper.selectCount(new LambdaQueryWrapper<SysUser>()
                .eq(SysUser::getUsername, request.getUsername()));
        if (exists != null && exists > 0) {
            throw new BusinessException("用户名已存在");
        }

        SysUser user = new SysUser();
        user.setUsername(request.getUsername());
        user.setPassword(passwordEncoder.encode(request.getPassword()));
        user.setRealName(request.getRealName());
        user.setRole(request.getRole());
        user.setPhone(request.getPhone());
        user.setStatus(request.getStatus() == null ? 1 : request.getStatus());
        user.setCreateTime(LocalDateTime.now());
        sysUserMapper.insert(user);

        return toVO(user);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void update(Long id, AdminUserUpdateRequest request) {
        SysUser existed = requireUser(id);
        if (StringUtils.hasText(request.getRealName())) {
            existed.setRealName(request.getRealName());
        }
        if (request.getPhone() != null) {
            existed.setPhone(request.getPhone());
        }
        if (StringUtils.hasText(request.getRole())) {
            existed.setRole(request.getRole());
        }
        if (request.getStatus() != null) {
            existed.setStatus(request.getStatus());
        }
        sysUserMapper.updateById(existed);
    }

    @Override
    public PageResult<AdminUserVO> list(String role, String keyword, Long page, Long size) {
        long pageNo = page == null || page < 1 ? 1 : page;
        long pageSize = size == null || size < 1 ? 10 : size;

        LambdaQueryWrapper<SysUser> wrapper = new LambdaQueryWrapper<>();
        if (StringUtils.hasText(role)) {
            wrapper.eq(SysUser::getRole, role);
        }
        if (StringUtils.hasText(keyword)) {
            wrapper.and(w -> w.like(SysUser::getUsername, keyword).or().like(SysUser::getRealName, keyword));
        }
        wrapper.orderByDesc(SysUser::getCreateTime);

        Page<SysUser> pageData = sysUserMapper.selectPage(new Page<>(pageNo, pageSize), wrapper);
        List<AdminUserVO> records = pageData.getRecords().stream().map(this::toVO).toList();
        return new PageResult<>(pageData.getTotal(), pageData.getCurrent(), pageData.getSize(), records);
    }

    @Override
    public AdminUserVO getById(Long id) {
        return toVO(requireUser(id));
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void disable(Long id) {
        SysUser existed = requireUser(id);
        existed.setStatus(0);
        sysUserMapper.updateById(existed);
    }

    private SysUser requireUser(Long id) {
        SysUser user = sysUserMapper.selectById(id);
        if (user == null) {
            throw new BusinessException("用户不存在");
        }
        return user;
    }

    private AdminUserVO toVO(SysUser user) {
        return new AdminUserVO(
                user.getId(),
                user.getUsername(),
                user.getRealName(),
                user.getRole(),
                user.getPhone(),
                user.getStatus(),
                user.getCreateTime()
        );
    }
}
