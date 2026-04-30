package com.xxx.discretelearning.config;

import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.common.Result;
import com.xxx.discretelearning.utils.JwtUtils;
import com.fasterxml.jackson.databind.ObjectMapper;
import io.jsonwebtoken.JwtException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;
import org.springframework.web.cors.CorsUtils;
import org.springframework.web.servlet.HandlerInterceptor;

@Component
public class JwtInterceptor implements HandlerInterceptor {

    private final JwtUtils jwtUtils;
    private final ObjectMapper objectMapper;

    public JwtInterceptor(JwtUtils jwtUtils, ObjectMapper objectMapper) {
        this.jwtUtils = jwtUtils;
        this.objectMapper = objectMapper;
    }

    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
        if (CorsUtils.isPreFlightRequest(request)) {
            response.setStatus(HttpServletResponse.SC_OK);
            return true;
        }

        String tokenHeader = request.getHeader(Constants.AUTHORIZATION_HEADER);
        if (!StringUtils.hasText(tokenHeader) || !tokenHeader.startsWith(Constants.BEARER_PREFIX)) {
            writeUnauthorized(response, "未登录或认证信息缺失");
            return false;
        }

        String token = tokenHeader.substring(Constants.BEARER_PREFIX.length());
        try {
            Long userId = jwtUtils.getUserId(token);
            String role = jwtUtils.getRole(token);
            request.setAttribute(Constants.LOGIN_USER_ID_ATTR, userId);
            request.setAttribute(Constants.LOGIN_USER_ROLE_ATTR, role);
            return true;
        } catch (JwtException | IllegalArgumentException ex) {
            writeUnauthorized(response, "登录状态已失效，请重新登录");
            return false;
        }
    }

    private void writeUnauthorized(HttpServletResponse response, String message) {
        try {
            response.setStatus(Constants.UNAUTHORIZED_CODE);
            response.setCharacterEncoding("UTF-8");
            response.setContentType("application/json;charset=UTF-8");
            String body = objectMapper.writeValueAsString(Result.fail(Constants.UNAUTHORIZED_CODE, message));
            response.getWriter().write(body);
        } catch (Exception ignored) {
            response.setStatus(Constants.UNAUTHORIZED_CODE);
        }
    }
}
