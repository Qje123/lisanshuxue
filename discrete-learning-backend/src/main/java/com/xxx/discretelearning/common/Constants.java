package com.xxx.discretelearning.common;

public final class Constants {

    private Constants() {
    }

    public static final Integer SUCCESS_CODE = 200;
    public static final Integer BAD_REQUEST_CODE = 400;
    public static final Integer UNAUTHORIZED_CODE = 401;
    public static final Integer FORBIDDEN_CODE = 403;
    public static final Integer BUSINESS_ERROR_CODE = 500;

    public static final String SUCCESS_MESSAGE = "success";
    public static final String AUTHORIZATION_HEADER = "Authorization";
    public static final String BEARER_PREFIX = "Bearer ";
    public static final String LOGIN_USER_ID_ATTR = "loginUserId";
    public static final String LOGIN_USER_ROLE_ATTR = "loginUserRole";

    public static final String ROLE_STUDENT = "STUDENT";
    public static final String ROLE_TEACHER = "TEACHER";
    public static final String ROLE_ADMIN = "ADMIN";
}
