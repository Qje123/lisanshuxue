package com.xxx.discretelearning.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import java.nio.file.Path;
import java.nio.file.Paths;

@Configuration
public class WebConfig implements WebMvcConfigurer {

    private final JwtInterceptor jwtInterceptor;

    @Value("${app.upload.assignment-image-dir:uploads/assignment-images}")
    private String assignmentImageDir;

    @Value("${app.upload.exam-answer-image-dir:uploads/exam-answer-images}")
    private String examAnswerImageDir;

    public WebConfig(JwtInterceptor jwtInterceptor) {
        this.jwtInterceptor = jwtInterceptor;
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(jwtInterceptor)
                .addPathPatterns("/api/**")
                .excludePathPatterns(
                        "/api/auth/login",
                        "/api/auth/register",
                        "/api/auth/register/classes",
                        "/api/health",
                        "/error"
                );
    }

    @Override
    public void addCorsMappings(CorsRegistry registry) {
        registry.addMapping("/**")
                .allowedOriginPatterns("*")
                .allowedMethods("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS")
                .allowedHeaders("*")
                .allowCredentials(false)
                .maxAge(3600);
    }

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        addUploadResourceHandler(registry, "/uploads/assignment-images/**", assignmentImageDir);
        addUploadResourceHandler(registry, "/uploads/exam-answer-images/**", examAnswerImageDir);
    }

    private void addUploadResourceHandler(ResourceHandlerRegistry registry, String pattern, String uploadPath) {
        Path uploadDir = Paths.get(uploadPath);
        if (!uploadDir.isAbsolute()) {
            uploadDir = Paths.get(System.getProperty("user.dir")).resolve(uploadPath);
        }
        String resourceLocation = uploadDir.toAbsolutePath().normalize().toUri().toString();
        if (!resourceLocation.endsWith("/")) {
            resourceLocation = resourceLocation + "/";
        }
        registry.addResourceHandler(pattern)
                .addResourceLocations(resourceLocation);
    }
}
