package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.PageResult;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.AdminClassCreateRequest;
import com.xxx.discretelearning.dto.AdminClassUpdateRequest;
import com.xxx.discretelearning.entity.Assignment;
import com.xxx.discretelearning.entity.ClassInfo;
import com.xxx.discretelearning.entity.ClassMember;
import com.xxx.discretelearning.entity.Paper;
import com.xxx.discretelearning.entity.SysUser;
import com.xxx.discretelearning.mapper.AssignmentMapper;
import com.xxx.discretelearning.mapper.ClassInfoMapper;
import com.xxx.discretelearning.mapper.ClassMemberMapper;
import com.xxx.discretelearning.mapper.PaperMapper;
import com.xxx.discretelearning.mapper.SysUserMapper;
import com.xxx.discretelearning.service.AdminClassService;
import com.xxx.discretelearning.vo.AdminClassVO;
import com.xxx.discretelearning.vo.ClassMemberVO;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class AdminClassServiceImpl implements AdminClassService {

    private final ClassInfoMapper classInfoMapper;
    private final ClassMemberMapper classMemberMapper;
    private final AssignmentMapper assignmentMapper;
    private final PaperMapper paperMapper;
    private final SysUserMapper sysUserMapper;

    public AdminClassServiceImpl(ClassInfoMapper classInfoMapper,
                                 ClassMemberMapper classMemberMapper,
                                 AssignmentMapper assignmentMapper,
                                 PaperMapper paperMapper,
                                 SysUserMapper sysUserMapper) {
        this.classInfoMapper = classInfoMapper;
        this.classMemberMapper = classMemberMapper;
        this.assignmentMapper = assignmentMapper;
        this.paperMapper = paperMapper;
        this.sysUserMapper = sysUserMapper;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public AdminClassVO create(Long teacherId, AdminClassCreateRequest request) {
        SysUser teacher = requireTeacher(teacherId);
        ClassInfo classInfo = new ClassInfo();
        classInfo.setClassName(request.getClassName());
        classInfo.setTeacherId(teacherId);
        classInfo.setCreateTime(LocalDateTime.now());
        classInfoMapper.insert(classInfo);
        return toClassVO(classInfo, teacher, 0L);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void update(Long teacherId, Long id, AdminClassUpdateRequest request) {
        ClassInfo classInfo = requireOwnedClass(teacherId, id);
        classInfo.setClassName(request.getClassName());
        classInfo.setTeacherId(teacherId);
        classInfoMapper.updateById(classInfo);
    }

    @Override
    public PageResult<AdminClassVO> list(Long teacherId, String keyword, Long page, Long size) {
        long pageNo = page == null || page < 1 ? 1 : page;
        long pageSize = size == null || size < 1 ? 10 : size;

        LambdaQueryWrapper<ClassInfo> wrapper = new LambdaQueryWrapper<>();
        wrapper.eq(ClassInfo::getTeacherId, teacherId);
        if (StringUtils.hasText(keyword)) {
            wrapper.like(ClassInfo::getClassName, keyword);
        }
        wrapper.orderByDesc(ClassInfo::getCreateTime);
        Page<ClassInfo> pageData = classInfoMapper.selectPage(new Page<>(pageNo, pageSize), wrapper);

        Set<Long> teacherIds = pageData.getRecords().stream().map(ClassInfo::getTeacherId).collect(Collectors.toSet());
        Map<Long, SysUser> teacherMap = sysUserMapper.selectBatchIds(teacherIds).stream()
                .collect(Collectors.toMap(SysUser::getId, Function.identity()));

        List<AdminClassVO> records = pageData.getRecords().stream().map(classInfo -> {
            Long studentCount = classMemberMapper.selectCount(
                    new LambdaQueryWrapper<ClassMember>().eq(ClassMember::getClassId, classInfo.getId()));
            return toClassVO(classInfo, teacherMap.get(classInfo.getTeacherId()), studentCount == null ? 0L : studentCount);
        }).toList();
        return new PageResult<>(pageData.getTotal(), pageData.getCurrent(), pageData.getSize(), records);
    }

    @Override
    public AdminClassVO getById(Long teacherId, Long id) {
        ClassInfo classInfo = requireOwnedClass(teacherId, id);
        SysUser teacher = sysUserMapper.selectById(classInfo.getTeacherId());
        Long studentCount = classMemberMapper.selectCount(
                new LambdaQueryWrapper<ClassMember>().eq(ClassMember::getClassId, classInfo.getId()));
        return toClassVO(classInfo, teacher, studentCount == null ? 0L : studentCount);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void delete(Long teacherId, Long id) {
        requireOwnedClass(teacherId, id);
        validateClassCanDelete(id);
        classInfoMapper.deleteById(id);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void addStudent(Long teacherId, Long classId, Long studentId) {
        requireOwnedClass(teacherId, classId);
        requireStudent(studentId);
        Long exists = classMemberMapper.selectCount(new LambdaQueryWrapper<ClassMember>()
                .eq(ClassMember::getClassId, classId)
                .eq(ClassMember::getStudentId, studentId));
        if (exists != null && exists > 0) {
            throw new BusinessException("学生已在该班级");
        }

        ClassMember member = new ClassMember();
        member.setClassId(classId);
        member.setStudentId(studentId);
        member.setJoinTime(LocalDateTime.now());
        classMemberMapper.insert(member);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void removeStudent(Long teacherId, Long classId, Long studentId) {
        requireOwnedClass(teacherId, classId);
        classMemberMapper.delete(new LambdaQueryWrapper<ClassMember>()
                .eq(ClassMember::getClassId, classId)
                .eq(ClassMember::getStudentId, studentId));
    }

    @Override
    public List<ClassMemberVO> members(Long teacherId, Long classId) {
        requireOwnedClass(teacherId, classId);
        List<ClassMember> memberList = classMemberMapper.selectList(
                new LambdaQueryWrapper<ClassMember>().eq(ClassMember::getClassId, classId).orderByDesc(ClassMember::getJoinTime));
        if (memberList.isEmpty()) {
            return List.of();
        }

        Set<Long> studentIds = memberList.stream().map(ClassMember::getStudentId).collect(Collectors.toSet());
        Map<Long, SysUser> studentMap = sysUserMapper.selectBatchIds(studentIds).stream()
                .collect(Collectors.toMap(SysUser::getId, Function.identity()));

        return memberList.stream().map(member -> {
            SysUser student = studentMap.get(member.getStudentId());
            if (student == null) {
                return new ClassMemberVO(member.getStudentId(), null, null, null, null, null, member.getJoinTime());
            }
            return new ClassMemberVO(
                    student.getId(),
                    student.getUsername(),
                    student.getRealName(),
                    student.getRole(),
                    student.getPhone(),
                    student.getStatus(),
                    member.getJoinTime()
            );
        }).toList();
    }

    private ClassInfo requireClass(Long id) {
        ClassInfo classInfo = classInfoMapper.selectById(id);
        if (classInfo == null) {
            throw new BusinessException("班级不存在");
        }
        return classInfo;
    }

    private ClassInfo requireOwnedClass(Long teacherId, Long classId) {
        ClassInfo classInfo = requireClass(classId);
        if (!teacherId.equals(classInfo.getTeacherId())) {
            throw new BusinessException(Constants.FORBIDDEN_CODE, "只能管理自己负责的班级");
        }
        return classInfo;
    }

    private SysUser requireTeacher(Long teacherId) {
        SysUser user = sysUserMapper.selectById(teacherId);
        if (user == null || !Constants.ROLE_TEACHER.equals(user.getRole())) {
            throw new BusinessException("授课教师不存在或角色不正确");
        }
        return user;
    }

    private void requireStudent(Long studentId) {
        SysUser user = sysUserMapper.selectById(studentId);
        if (user == null || !Constants.ROLE_STUDENT.equals(user.getRole())) {
            throw new BusinessException("学生不存在或角色不正确");
        }
    }

    private void validateClassCanDelete(Long classId) {
        Long memberCount = classMemberMapper.selectCount(
                new LambdaQueryWrapper<ClassMember>().eq(ClassMember::getClassId, classId));
        Long assignmentCount = assignmentMapper.selectCount(
                new LambdaQueryWrapper<Assignment>().eq(Assignment::getClassId, classId));
        Long paperCount = paperMapper.selectCount(
                new LambdaQueryWrapper<Paper>().eq(Paper::getClassId, classId));
        if ((memberCount != null && memberCount > 0)
                || (assignmentCount != null && assignmentCount > 0)
                || (paperCount != null && paperCount > 0)) {
            throw new BusinessException(Constants.BAD_REQUEST_CODE, "该班级已存在学生、作业或试卷记录，不能删除");
        }
    }

    private AdminClassVO toClassVO(ClassInfo classInfo, SysUser teacher, Long studentCount) {
        return new AdminClassVO(
                classInfo.getId(),
                classInfo.getClassName(),
                classInfo.getTeacherId(),
                teacher == null ? null : teacher.getRealName(),
                studentCount,
                classInfo.getCreateTime()
        );
    }
}
