package com.xxx.discretelearning;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@MapperScan("com.xxx.discretelearning.mapper")
@SpringBootApplication
public class DiscreteLearningApplication {

    public static void main(String[] args) {
        SpringApplication.run(DiscreteLearningApplication.class, args);
    }
}
