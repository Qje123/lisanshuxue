package com.xxx.discretelearning.service.impl;

import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.service.AssignmentImageStorageService;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.util.Locale;
import java.util.UUID;

@Service
public class AssignmentImageStorageServiceImpl implements AssignmentImageStorageService {

    private static final long MAX_FILE_SIZE = 5L * 1024 * 1024;
    private static final String PUBLIC_PATH_PREFIX = "/uploads/assignment-images/";

    @Value("${app.upload.assignment-image-dir:uploads/assignment-images}")
    private String assignmentImageDir;

    @Override
    public String storeStudentAssignmentImage(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw new BusinessException("请先选择要上传的图片");
        }
        if (file.getSize() > MAX_FILE_SIZE) {
            throw new BusinessException("图片大小不能超过5MB");
        }

        String originalFilename = file.getOriginalFilename();
        String extension = resolveExtension(originalFilename);
        if (!isSupportedImage(extension)) {
            throw new BusinessException("仅支持 jpg、jpeg、png、webp 图片");
        }

        Path uploadDir = resolveUploadDir();
        try {
            Files.createDirectories(uploadDir);
            String fileName = UUID.randomUUID().toString().replace("-", "") + "." + extension;
            Path targetFile = uploadDir.resolve(fileName);
            Files.copy(file.getInputStream(), targetFile, StandardCopyOption.REPLACE_EXISTING);
            return PUBLIC_PATH_PREFIX + fileName;
        } catch (IOException ex) {
            throw new BusinessException("保存图片失败，请稍后重试");
        }
    }

    private Path resolveUploadDir() {
        Path configuredPath = Paths.get(assignmentImageDir);
        if (configuredPath.isAbsolute()) {
            return configuredPath;
        }
        return Paths.get(System.getProperty("user.dir")).resolve(assignmentImageDir);
    }

    private String resolveExtension(String originalFilename) {
        if (!StringUtils.hasText(originalFilename) || !originalFilename.contains(".")) {
            return "";
        }
        return originalFilename.substring(originalFilename.lastIndexOf('.') + 1).toLowerCase(Locale.ROOT);
    }

    private boolean isSupportedImage(String extension) {
        return "jpg".equals(extension)
                || "jpeg".equals(extension)
                || "png".equals(extension)
                || "webp".equals(extension);
    }
}
