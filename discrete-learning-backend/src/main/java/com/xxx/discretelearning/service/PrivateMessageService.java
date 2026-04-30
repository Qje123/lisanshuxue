package com.xxx.discretelearning.service;

import com.xxx.discretelearning.dto.PrivateMessageSendRequest;
import com.xxx.discretelearning.vo.MessageContactVO;
import com.xxx.discretelearning.vo.MessageDetailVO;
import com.xxx.discretelearning.vo.MessageListVO;

import java.util.List;

public interface PrivateMessageService {

    List<MessageContactVO> listContacts(Long userId, String keyword);

    void send(Long senderId, PrivateMessageSendRequest request);

    List<MessageListVO> listInbox(Long userId);

    List<MessageListVO> listOutbox(Long userId);

    MessageDetailVO getDetail(Long userId, Long messageId);

    void markRead(Long userId, Long messageId);

    void delete(Long userId, Long messageId);
}
