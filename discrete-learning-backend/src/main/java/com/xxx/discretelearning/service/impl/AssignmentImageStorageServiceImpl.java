package com.xxx.discretelearning.service.impl;

import com.aliyun.oss.ClientException;
import com.aliyun.oss.OSS;
import com.aliyun.oss.OSSClientBuilder;
import com.aliyun.oss.OSSException;
import com.aliyun.oss.model.ObjectMetadata;
import com.xxx.discretelearning.common.exception.BusinessException;
import com.xxx.discretelearning.service.AssignmentImageStorageService;
import jakarta.annotation.PostConstruct;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

@Service
@Slf4j
public class AssignmentImageStorageServiceImpl implements AssignmentImageStorageService {

    private static final long MAX_IMAGE_SIZE = 5L * 1024 * 1024;
    private static final long MAX_VIDEO_SIZE = 300L * 1024 * 1024;
    private static final Set<String> SUPPORTED_IMAGE_EXTENSIONS = Set.of("jpg", "jpeg", "png", "webp");
    private static final Set<String> SUPPORTED_VIDEO_EXTENSIONS = Set.of("mp4", "flv", "avi");

    @Value("${app.oss.endpoint:}")
    private String endpoint;

    @Value("${app.oss.bucket-name:}")
    private String bucketName;

    @Value("${app.oss.public-base-url:}")
    private String publicBaseUrl;

    @Value("${app.oss.access-key-id:}")
    private String accessKeyId;

    @Value("${app.oss.access-key-secret:}")
    private String accessKeySecret;

    @Value("${app.oss.assignment-image-prefix:assignment-images/}")
    private String assignmentImagePrefix;

    @Value("${app.oss.exam-image-prefix:exam-answer-images/}")
    private String examImagePrefix;

    @Value("${app.oss.video-prefix:chapter-videos/}")
    private String videoPrefix;

    @Value("${app.oss.avatar-prefix:user-avatars/}")
    private String avatarPrefix;

    @PostConstruct
    public void logOssConfigFingerprint() {
        endpoint = trimOssValue(endpoint);
        bucketName = trimOssValue(bucketName);
        publicBaseUrl = trimOssValue(publicBaseUrl);
        accessKeyId = trimOssValue(accessKeyId);
        accessKeySecret = trimOssValue(accessKeySecret);

        log.info("OSS config loaded, endpoint={}, bucket={}, publicBaseUrl={}, accessKeyIdPrefix={}, accessKeySecretLength={}, accessKeySecretSha256Prefix={}",
                endpoint,
                bucketName,
                publicBaseUrl,
                maskAccessKeyId(accessKeyId),
                StringUtils.hasText(accessKeySecret) ? accessKeySecret.length() : 0,
                sha256Prefix(accessKeySecret));
    }

    @Override
    public String storeStudentAssignmentImage(MultipartFile file) {
        return storeObject(file, assignmentImagePrefix, MAX_IMAGE_SIZE, SUPPORTED_IMAGE_EXTENSIONS, "图片");
    }

    @Override
    public String storeStudentExamImage(MultipartFile file) {
        return storeObject(file, examImagePrefix, MAX_IMAGE_SIZE, SUPPORTED_IMAGE_EXTENSIONS, "图片");
    }

    @Override
    public String storeChapterVideo(MultipartFile file) {
        return storeObject(file, videoPrefix, MAX_VIDEO_SIZE, SUPPORTED_VIDEO_EXTENSIONS, "视频");
    }

    @Override
    public String storeUserAvatar(MultipartFile file) {
        return storeObject(file, avatarPrefix, MAX_IMAGE_SIZE, SUPPORTED_IMAGE_EXTENSIONS, "头像图片");
    }

    private String storeObject(MultipartFile file,
                               String objectPrefix,
                               long maxFileSize,
                               Set<String> supportedExtensions,
                               String fileTypeName) {
        validateOssConfig();
        validateFile(file, maxFileSize, supportedExtensions, fileTypeName);

        String extension = resolveExtension(file.getOriginalFilename());
        String objectName = normalizePrefix(objectPrefix)
                + UUID.randomUUID().toString().replace("-", "")
                + "."
                + extension;

        OSS ossClient = new OSSClientBuilder().build(endpoint, accessKeyId, accessKeySecret);
        try {
            ObjectMetadata metadata = new ObjectMetadata();
            metadata.setContentLength(file.getSize());
            metadata.setContentType(resolveContentType(extension, file.getContentType()));
            ossClient.putObject(bucketName, objectName, file.getInputStream(), metadata);
            return normalizeBaseUrl(publicBaseUrl) + "/" + objectName;
        } catch (OSSException | ClientException ex) {
            log.warn("OSS upload failed, endpoint={}, bucket={}, objectName={}, accessKeyIdPrefix={}, accessKeySecretLength={}, accessKeySecretSha256Prefix={}",
                    endpoint,
                    bucketName,
                    objectName,
                    maskAccessKeyId(accessKeyId),
                    StringUtils.hasText(accessKeySecret) ? accessKeySecret.length() : 0,
                    sha256Prefix(accessKeySecret),
                    ex);
            throw new BusinessException("上传到阿里云OSS失败，请检查Bucket权限和AccessKey配置");
        } catch (IOException ex) {
            throw new BusinessException("读取上传文件失败，请稍后重试");
        } finally {
            ossClient.shutdown();
        }
    }

    private void validateOssConfig() {
        if (!StringUtils.hasText(endpoint)
                || !StringUtils.hasText(bucketName)
                || !StringUtils.hasText(publicBaseUrl)
                || !StringUtils.hasText(accessKeyId)
                || !StringUtils.hasText(accessKeySecret)) {
            throw new BusinessException("阿里云OSS配置不完整，请先配置环境变量和Bucket信息");
        }
    }

    private void validateFile(MultipartFile file,
                              long maxFileSize,
                              Set<String> supportedExtensions,
                              String fileTypeName) {
        if (file == null || file.isEmpty()) {
            throw new BusinessException("请先选择要上传的" + fileTypeName);
        }
        if (file.getSize() > maxFileSize) {
            throw new BusinessException(fileTypeName + "大小不能超过" + formatSize(maxFileSize));
        }

        String extension = resolveExtension(file.getOriginalFilename());
        if (!supportedExtensions.contains(extension)) {
            throw new BusinessException("不支持的" + fileTypeName + "格式");
        }
    }

    private String resolveExtension(String originalFilename) {
        if (!StringUtils.hasText(originalFilename) || !originalFilename.contains(".")) {
            return "";
        }
        return originalFilename.substring(originalFilename.lastIndexOf('.') + 1).toLowerCase(Locale.ROOT);
    }

    private String normalizePrefix(String prefix) {
        String safePrefix = StringUtils.hasText(prefix) ? prefix.trim() : "";
        if (safePrefix.startsWith("/")) {
            safePrefix = safePrefix.substring(1);
        }
        if (safePrefix.length() > 0 && !safePrefix.endsWith("/")) {
            safePrefix = safePrefix + "/";
        }
        return safePrefix;
    }

    private String normalizeBaseUrl(String baseUrl) {
        String safeBaseUrl = baseUrl.trim();
        while (safeBaseUrl.endsWith("/")) {
            safeBaseUrl = safeBaseUrl.substring(0, safeBaseUrl.length() - 1);
        }
        return safeBaseUrl;
    }

    private String formatSize(long size) {
        return (size / 1024 / 1024) + "MB";
    }

    private String resolveContentType(String extension, String fallbackContentType) {
        if ("jpg".equals(extension) || "jpeg".equals(extension)) {
            return "image/jpeg";
        }
        if ("png".equals(extension)) {
            return "image/png";
        }
        if ("webp".equals(extension)) {
            return "image/webp";
        }
        if ("mp4".equals(extension) || "m4v".equals(extension)) {
            return "video/mp4";
        }
        if ("flv".equals(extension)) {
            return "video/x-flv";
        }
        if ("avi".equals(extension)) {
            return "video/x-msvideo";
        }
        return StringUtils.hasText(fallbackContentType) ? fallbackContentType : "application/octet-stream";
    }

    private String maskAccessKeyId(String value) {
        if (!StringUtils.hasText(value) || value.length() <= 8) {
            return "empty";
        }
        return value.substring(0, 4) + "****" + value.substring(value.length() - 4);
    }

    private String trimOssValue(String value) {
        return StringUtils.hasText(value) ? value.trim() : "";
    }

    private String sha256Prefix(String value) {
        if (!StringUtils.hasText(value)) {
            return "empty";
        }
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(value.getBytes(StandardCharsets.UTF_8));
            StringBuilder builder = new StringBuilder();
            for (int i = 0; i < Math.min(4, hash.length); i++) {
                builder.append(String.format("%02x", hash[i]));
            }
            return builder.toString();
        } catch (NoSuchAlgorithmException ex) {
            return "unknown";
        }
    }
}
