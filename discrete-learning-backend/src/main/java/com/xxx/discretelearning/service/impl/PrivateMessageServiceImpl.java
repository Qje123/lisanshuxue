package com.xxx.discretelearning.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.dto.PrivateMessageSendRequest;
import com.xxx.discretelearning.entity.PrivateMessage;
import com.xxx.discretelearning.entity.SysUser;
import com.xxx.discretelearning.mapper.PrivateMessageMapper;
import com.xxx.discretelearning.mapper.SysUserMapper;
import com.xxx.discretelearning.service.PrivateMessageService;
import com.xxx.discretelearning.vo.MessageContactVO;
import com.xxx.discretelearning.vo.MessageDetailVO;
import com.xxx.discretelearning.vo.MessageListVO;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.Comparator;
import java.util.Locale;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class PrivateMessageServiceImpl implements PrivateMessageService {

    private static final Integer UNREAD = 0;
    private static final Integer READ = 1;
    private static final Integer NOT_DELETED = 0;
    private static final Integer DELETED = 1;
    private static final int CONTENT_SUMMARY_LENGTH = 60;

    private final PrivateMessageMapper privateMessageMapper;
    private final SysUserMapper sysUserMapper;

    public PrivateMessageServiceImpl(PrivateMessageMapper privateMessageMapper,
                                     SysUserMapper sysUserMapper) {
        this.privateMessageMapper = privateMessageMapper;
        this.sysUserMapper = sysUserMapper;
    }

    @Override
    public List<MessageContactVO> listContacts(Long userId, String keyword) {
        String normalizedKeyword = keyword == null ? "" : keyword.trim();
        return loadUsers().values().stream()
                .filter(user -> !userId.equals(user.getId()))
                .filter(user -> matchKeyword(user, normalizedKeyword))
                .sorted(Comparator.comparing(SysUser::getRole)
                        .thenComparing(this::resolveDisplayName))
                .map(user -> new MessageContactVO(user.getId(), user.getUsername(), resolveDisplayName(user), user.getRole(), user.getAvatarUrl()))
                .toList();
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void send(Long senderId, PrivateMessageSendRequest request) {
        Map<Long, SysUser> userMap = loadUsers();
        SysUser receiver = userMap.get(request.getReceiverId());
        if (receiver == null) {
            throw new BusinessException("接收人不存在");
        }
        if (senderId.equals(request.getReceiverId())) {
            throw new BusinessException("不能给自己发送私信");
        }

        PrivateMessage message = new PrivateMessage();
        message.setSenderId(senderId);
        message.setReceiverId(request.getReceiverId());
        message.setTitle(request.getTitle().trim());
        message.setContent(request.getContent().trim());
        message.setSendTime(LocalDateTime.now());
        message.setIsRead(UNREAD);
        message.setSenderDeleted(NOT_DELETED);
        message.setReceiverDeleted(NOT_DELETED);
        privateMessageMapper.insert(message);
    }

    @Override
    public List<MessageListVO> listInbox(Long userId) {
        List<PrivateMessage> messages = privateMessageMapper.selectList(new LambdaQueryWrapper<PrivateMessage>()
                .eq(PrivateMessage::getReceiverId, userId)
                .eq(PrivateMessage::getReceiverDeleted, NOT_DELETED)
                .orderByDesc(PrivateMessage::getSendTime)
                .orderByDesc(PrivateMessage::getId));
        return buildMessageList(messages);
    }

    @Override
    public List<MessageListVO> listOutbox(Long userId) {
        List<PrivateMessage> messages = privateMessageMapper.selectList(new LambdaQueryWrapper<PrivateMessage>()
                .eq(PrivateMessage::getSenderId, userId)
                .eq(PrivateMessage::getSenderDeleted, NOT_DELETED)
                .orderByDesc(PrivateMessage::getSendTime)
                .orderByDesc(PrivateMessage::getId));
        return buildMessageList(messages);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public MessageDetailVO getDetail(Long userId, Long messageId) {
        PrivateMessage message = requireVisibleMessage(userId, messageId);
        if (userId.equals(message.getReceiverId()) && UNREAD.equals(message.getIsRead())) {
            message.setIsRead(READ);
            privateMessageMapper.updateById(message);
        }
        SysUser sender = sysUserMapper.selectById(message.getSenderId());
        SysUser receiver = sysUserMapper.selectById(message.getReceiverId());
        return new MessageDetailVO(
                message.getId(),
                message.getSenderId(),
                resolveDisplayName(sender),
                resolveAvatarUrl(sender),
                sender == null ? null : sender.getRole(),
                message.getReceiverId(),
                resolveDisplayName(receiver),
                resolveAvatarUrl(receiver),
                receiver == null ? null : receiver.getRole(),
                message.getTitle(),
                message.getContent(),
                message.getSendTime(),
                message.getIsRead()
        );
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void markRead(Long userId, Long messageId) {
        PrivateMessage message = privateMessageMapper.selectById(messageId);
        if (message == null || !userId.equals(message.getReceiverId()) || DELETED.equals(message.getReceiverDeleted())) {
            throw new BusinessException("私信不存在");
        }
        message.setIsRead(READ);
        privateMessageMapper.updateById(message);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void delete(Long userId, Long messageId) {
        PrivateMessage message = privateMessageMapper.selectById(messageId);
        if (message == null) {
            throw new BusinessException("私信不存在");
        }
        if (userId.equals(message.getSenderId())) {
            if (DELETED.equals(message.getSenderDeleted())) {
                throw new BusinessException("私信不存在");
            }
            message.setSenderDeleted(DELETED);
            privateMessageMapper.updateById(message);
            return;
        }
        if (userId.equals(message.getReceiverId())) {
            if (DELETED.equals(message.getReceiverDeleted())) {
                throw new BusinessException("私信不存在");
            }
            message.setReceiverDeleted(DELETED);
            privateMessageMapper.updateById(message);
            return;
        }
        throw new BusinessException(Constants.FORBIDDEN_CODE, "无权删除该私信");
    }

    private Map<Long, SysUser> loadUsers() {
        return sysUserMapper.selectList(new LambdaQueryWrapper<SysUser>())
                .stream()
                .collect(Collectors.toMap(SysUser::getId, Function.identity()));
    }

    private boolean matchKeyword(SysUser user, String keyword) {
        if (keyword.isEmpty()) {
            return true;
        }
        String normalized = keyword.toLowerCase(Locale.ROOT);
        String username = user.getUsername() == null ? "" : user.getUsername().toLowerCase(Locale.ROOT);
        String realName = user.getRealName() == null ? "" : user.getRealName().toLowerCase(Locale.ROOT);
        String nickname = user.getNickname() == null ? "" : user.getNickname().toLowerCase(Locale.ROOT);
        return username.contains(normalized) || realName.contains(normalized) || nickname.contains(normalized);
    }

    private List<MessageListVO> buildMessageList(List<PrivateMessage> messages) {
        if (messages.isEmpty()) {
            return List.of();
        }
        Set<Long> userIds = messages.stream()
                .flatMap(message -> java.util.stream.Stream.of(message.getSenderId(), message.getReceiverId()))
                .collect(Collectors.toSet());
        Map<Long, SysUser> userMap = sysUserMapper.selectBatchIds(userIds).stream()
                .collect(Collectors.toMap(SysUser::getId, Function.identity()));
        return messages.stream()
                .map(message -> new MessageListVO(
                        message.getId(),
                        message.getSenderId(),
                    resolveDisplayName(userMap.get(message.getSenderId())),
                        resolveAvatarUrl(userMap.get(message.getSenderId())),
                        message.getReceiverId(),
                    resolveDisplayName(userMap.get(message.getReceiverId())),
                        resolveAvatarUrl(userMap.get(message.getReceiverId())),
                        message.getTitle(),
                        buildSummary(message.getContent()),
                        message.getSendTime(),
                        message.getIsRead()
                ))
                .toList();
    }

    private PrivateMessage requireVisibleMessage(Long userId, Long messageId) {
        PrivateMessage message = privateMessageMapper.selectById(messageId);
        if (message == null) {
            throw new BusinessException("私信不存在");
        }
        if (userId.equals(message.getSenderId()) && NOT_DELETED.equals(message.getSenderDeleted())) {
            return message;
        }
        if (userId.equals(message.getReceiverId()) && NOT_DELETED.equals(message.getReceiverDeleted())) {
            return message;
        }
        throw new BusinessException(Constants.FORBIDDEN_CODE, "无权查看该私信");
    }

    private String resolveAvatarUrl(SysUser user) {
        return user == null ? null : user.getAvatarUrl();
    }

    private String resolveDisplayName(SysUser user) {
        if (user == null) {
            return "";
        }
        if (user.getNickname() != null && !user.getNickname().isBlank()) {
            return user.getNickname();
        }
        if (user.getRealName() != null && !user.getRealName().isBlank()) {
            return user.getRealName();
        }
        return user.getUsername() == null ? "" : user.getUsername();
    }

    private String buildSummary(String content) {
        if (content == null || content.length() <= CONTENT_SUMMARY_LENGTH) {
            return content;
        }
        return content.substring(0, CONTENT_SUMMARY_LENGTH) + "...";
    }
}
