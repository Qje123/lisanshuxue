package com.xxx.discretelearning.service;

import com.xxx.discretelearning.dto.ForumPostCreateRequest;
import com.xxx.discretelearning.dto.ForumReplyCreateRequest;
import com.xxx.discretelearning.vo.ForumPostDetailVO;
import com.xxx.discretelearning.vo.ForumPostListVO;
import com.xxx.discretelearning.vo.ForumReplyVO;

import java.util.List;

public interface ForumService {

    void createPost(Long userId, ForumPostCreateRequest request);

    List<ForumPostListVO> listPosts(String postType);

    ForumPostDetailVO getPostDetail(Long postId);

    void deletePost(Long userId, String role, Long postId);

    void createReply(Long userId, Long postId, ForumReplyCreateRequest request);

    List<ForumReplyVO> listReplies(Long postId);

    void deleteReply(Long userId, String role, Long replyId);
}
