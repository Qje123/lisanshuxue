package com.xxx.discretelearning.service;

import com.xxx.discretelearning.common.PageResult;
import com.xxx.discretelearning.dto.AdminClassCreateRequest;
import com.xxx.discretelearning.dto.AdminClassUpdateRequest;
import com.xxx.discretelearning.vo.AdminClassVO;
import com.xxx.discretelearning.vo.ClassMemberVO;

import java.util.List;

public interface AdminClassService {

    AdminClassVO create(Long teacherId, AdminClassCreateRequest request);

    void update(Long teacherId, Long id, AdminClassUpdateRequest request);

    PageResult<AdminClassVO> list(Long teacherId, String keyword, Long page, Long size);

    AdminClassVO getById(Long teacherId, Long id);

    void delete(Long teacherId, Long id);

    void addStudent(Long teacherId, Long classId, Long studentId);

    void removeStudent(Long teacherId, Long classId, Long studentId);

    List<ClassMemberVO> members(Long teacherId, Long classId);
}
