package com.xxx.discretelearning.service;

import org.springframework.web.multipart.MultipartFile;

public interface AssignmentImageStorageService {

    String storeStudentAssignmentImage(MultipartFile file);

    String storeStudentExamImage(MultipartFile file);

    String storeChapterVideo(MultipartFile file);

    String storeUserAvatar(MultipartFile file);
}
