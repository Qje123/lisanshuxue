package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.ForumPostCreateRequest;
import com.xxx.discretelearning.dto.ForumReplyCreateRequest;
import com.xxx.discretelearning.entity.ForumPost;
import com.xxx.discretelearning.entity.SysUser;
import com.xxx.discretelearning.mapper.ForumPostMapper;
import com.xxx.discretelearning.mapper.SysUserMapper;
import com.xxx.discretelearning.service.ForumService;
import com.xxx.discretelearning.vo.ForumPostDetailVO;
import com.xxx.discretelearning.vo.ForumPostListVO;
import com.xxx.discretelearning.vo.ForumReplyVO;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class ForumServiceImpl implements ForumService {

    private static final Integer NOT_DELETED = 0;
    private static final Integer DELETED = 1;
    private static final int CONTENT_SUMMARY_LENGTH = 60;
    private static final Set<String> VALID_POST_TYPES = Set.of("STUDY", "HELP", "EXAM", "EXPERIENCE");

    private final ForumPostMapper forumPostMapper;
    private final SysUserMapper sysUserMapper;

    public ForumServiceImpl(ForumPostMapper forumPostMapper,
                            SysUserMapper sysUserMapper) {
        this.forumPostMapper = forumPostMapper;
        this.sysUserMapper = sysUserMapper;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void createPost(Long userId, ForumPostCreateRequest request) {
        ForumPost forumPost = new ForumPost();
        forumPost.setParentId(null);
        forumPost.setUserId(userId);
        forumPost.setTitle(request.getTitle().trim());
        forumPost.setPostType(normalizePostType(request.getPostType(), false));
        forumPost.setContent(request.getContent().trim());
        forumPost.setCreateTime(LocalDateTime.now());
        forumPost.setUpdateTime(LocalDateTime.now());
        forumPost.setIsDeleted(NOT_DELETED);
        forumPostMapper.insert(forumPost);
    }

    @Override
    public List<ForumPostListVO> listPosts(String postType) {
        String normalizedPostType = normalizePostType(postType, true);
        LambdaQueryWrapper<ForumPost> queryWrapper = new LambdaQueryWrapper<ForumPost>()
                .isNull(ForumPost::getParentId)
                .eq(ForumPost::getIsDeleted, NOT_DELETED);
        if (normalizedPostType != null) {
            queryWrapper.eq(ForumPost::getPostType, normalizedPostType);
        }
        queryWrapper.orderByDesc(ForumPost::getCreateTime)
                .orderByDesc(ForumPost::getId);
        List<ForumPost> posts = forumPostMapper.selectList(queryWrapper);
        if (posts.isEmpty()) {
            return List.of();
        }

        Map<Long, SysUser> userMap = loadUserMap(posts.stream().map(ForumPost::getUserId).collect(Collectors.toSet()));
        Map<Long, Integer> replyCountMap = loadReplyCountMap(posts.stream().map(ForumPost::getId).collect(Collectors.toSet()));

        return posts.stream()
                .map(post -> new ForumPostListVO(
                        post.getId(),
                        post.getTitle(),
                        post.getPostType(),
                        buildContentSummary(post.getContent()),
                        resolveUserName(userMap.get(post.getUserId())),
                        resolveAvatarUrl(userMap.get(post.getUserId())),
                        post.getCreateTime(),
                        replyCountMap.getOrDefault(post.getId(), 0)
                ))
                .toList();
    }

    @Override
    public ForumPostDetailVO getPostDetail(Long postId) {
        ForumPost post = requireVisibleRootPost(postId);
        SysUser user = sysUserMapper.selectById(post.getUserId());
        Integer replyCount = loadReplyCountMap(Set.of(postId)).getOrDefault(postId, 0);
        return new ForumPostDetailVO(
                post.getId(),
                post.getTitle(),
                post.getPostType(),
                post.getContent(),
                post.getUserId(),
                resolveUserName(user),
                resolveAvatarUrl(user),
                post.getCreateTime(),
                post.getUpdateTime(),
                replyCount
        );
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void deletePost(Long userId, String role, Long postId) {
        ForumPost post = requireVisibleRootPost(postId);
        validateDeletePermission(userId, role, post.getUserId());
        post.setIsDeleted(DELETED);
        post.setUpdateTime(LocalDateTime.now());
        forumPostMapper.updateById(post);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void createReply(Long userId, Long postId, ForumReplyCreateRequest request) {
        ForumPost parentPost = requireVisibleRootPost(postId);
        ForumPost reply = new ForumPost();
        reply.setParentId(postId);
        reply.setUserId(userId);
        reply.setTitle(null);
        reply.setPostType(parentPost.getPostType());
        reply.setContent(request.getContent().trim());
        reply.setCreateTime(LocalDateTime.now());
        reply.setUpdateTime(LocalDateTime.now());
        reply.setIsDeleted(NOT_DELETED);
        forumPostMapper.insert(reply);
    }

    @Override
    public List<ForumReplyVO> listReplies(Long postId) {
        requireVisibleRootPost(postId);
        List<ForumPost> replies = forumPostMapper.selectList(new LambdaQueryWrapper<ForumPost>()
                .eq(ForumPost::getParentId, postId)
                .eq(ForumPost::getIsDeleted, NOT_DELETED)
                .orderByAsc(ForumPost::getCreateTime)
                .orderByAsc(ForumPost::getId));
        if (replies.isEmpty()) {
            return List.of();
        }
        Map<Long, SysUser> userMap = loadUserMap(replies.stream().map(ForumPost::getUserId).collect(Collectors.toSet()));
        return replies.stream()
                .map(reply -> new ForumReplyVO(
                        reply.getId(),
                        reply.getParentId(),
                        reply.getUserId(),
                        resolveUserName(userMap.get(reply.getUserId())),
                        resolveAvatarUrl(userMap.get(reply.getUserId())),
                        reply.getContent(),
                        reply.getCreateTime()
                ))
                .toList();
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void deleteReply(Long userId, String role, Long replyId) {
        ForumPost reply = requireVisibleReply(replyId);
        validateDeletePermission(userId, role, reply.getUserId());
        reply.setIsDeleted(DELETED);
        reply.setUpdateTime(LocalDateTime.now());
        forumPostMapper.updateById(reply);
    }

    private ForumPost requireVisibleRootPost(Long postId) {
        ForumPost post = forumPostMapper.selectById(postId);
        if (post == null || post.getParentId() != null || DELETED.equals(post.getIsDeleted())) {
            throw new BusinessException("帖子不存在");
        }
        return post;
    }

    private ForumPost requireVisibleReply(Long replyId) {
        ForumPost reply = forumPostMapper.selectById(replyId);
        if (reply == null || reply.getParentId() == null || DELETED.equals(reply.getIsDeleted())) {
            throw new BusinessException("回复不存在");
        }
        return reply;
    }

    private void validateDeletePermission(Long currentUserId, String role, Long contentOwnerId) {
        boolean canModerate = Constants.ROLE_TEACHER.equals(role);
        if (canModerate || currentUserId.equals(contentOwnerId)) {
            return;
        }
        throw new BusinessException(Constants.FORBIDDEN_CODE, "无权限删除该内容");
    }

    private Map<Long, SysUser> loadUserMap(Set<Long> userIds) {
        if (userIds.isEmpty()) {
            return Map.of();
        }
        return sysUserMapper.selectBatchIds(userIds).stream()
                .collect(Collectors.toMap(SysUser::getId, Function.identity()));
    }

    private Map<Long, Integer> loadReplyCountMap(Set<Long> postIds) {
        if (postIds.isEmpty()) {
            return Map.of();
        }
        return forumPostMapper.selectList(new LambdaQueryWrapper<ForumPost>()
                        .in(ForumPost::getParentId, postIds)
                        .eq(ForumPost::getIsDeleted, NOT_DELETED))
                .stream()
                .collect(Collectors.groupingBy(ForumPost::getParentId, Collectors.collectingAndThen(Collectors.counting(), Long::intValue)));
    }

    private String resolveUserName(SysUser user) {
        if (user == null) {
            return null;
        }
        if (user.getNickname() != null && !user.getNickname().isBlank()) {
            return user.getNickname();
        }
        if (user.getRealName() != null && !user.getRealName().isBlank()) {
            return user.getRealName();
        }
        return user.getUsername();
    }

    private String resolveAvatarUrl(SysUser user) {
        return user == null ? null : user.getAvatarUrl();
    }

    private String buildContentSummary(String content) {
        if (content == null || content.length() <= CONTENT_SUMMARY_LENGTH) {
            return content;
        }
        return content.substring(0, CONTENT_SUMMARY_LENGTH) + "...";
    }

    private String normalizePostType(String postType, boolean allowBlank) {
        if (postType == null) {
            return null;
        }
        String normalized = postType.trim().toUpperCase();
        if (normalized.isEmpty()) {
            return allowBlank ? null : normalized;
        }
        if (!VALID_POST_TYPES.contains(normalized)) {
            throw new BusinessException("帖子类型不合法");
        }
        return normalized;
    }
}
