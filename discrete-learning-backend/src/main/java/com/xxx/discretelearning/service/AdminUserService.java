package com.xxx.discretelearning.service;

import com.xxx.discretelearning.common.PageResult;
import com.xxx.discretelearning.dto.AdminUserCreateRequest;
import com.xxx.discretelearning.dto.AdminUserUpdateRequest;
import com.xxx.discretelearning.vo.AdminUserVO;

public interface AdminUserService {

    AdminUserVO create(AdminUserCreateRequest request);

    void update(Long id, AdminUserUpdateRequest request);

    PageResult<AdminUserVO> list(String role, String keyword, Long page, Long size);

    AdminUserVO getById(Long id);

    void disable(Long id);
}
