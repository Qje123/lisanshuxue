package com.xxx.discretelearning;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.xxx.discretelearning.common.Constants;
import com.xxx.discretelearning.dto.TeacherQuestionCreateRequest;
import com.xxx.discretelearning.entity.Chapter;
import com.xxx.discretelearning.entity.SysUser;
import com.xxx.discretelearning.mapper.ChapterMapper;
import com.xxx.discretelearning.mapper.SysUserMapper;
import com.xxx.discretelearning.service.QuestionService;
import com.xxx.discretelearning.utils.JwtUtils;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.annotation.Transactional;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
class QuestionServiceCreateTest {

    @Autowired
    private QuestionService questionService;

    @Autowired
    private SysUserMapper sysUserMapper;

    @Autowired
    private ChapterMapper chapterMapper;

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private JwtUtils jwtUtils;

    @Test
    @Transactional
    void createSingleQuestionShouldNotThrow() {
        SysUser teacher = sysUserMapper.selectOne(new LambdaQueryWrapper<SysUser>()
                .eq(SysUser::getUsername, "teacher01")
                .last("LIMIT 1"));
        Chapter chapter = chapterMapper.selectOne(new LambdaQueryWrapper<Chapter>()
                .eq(Chapter::getTeacherId, teacher.getId())
                .last("LIMIT 1"));

        TeacherQuestionCreateRequest request = new TeacherQuestionCreateRequest();
        request.setChapterId(chapter.getId());
        request.setQuestionType("SINGLE");
        request.setDifficulty("MEDIUM");
        request.setStem("测试题：A∩B 等于？");
        request.setOptionA("1");
        request.setOptionB("2");
        request.setOptionC("3");
        request.setOptionD("4");
        request.setCorrectAnswer("B");
        request.setAnalysis("测试解析");
        request.setScore(new java.math.BigDecimal("5"));

        assertDoesNotThrow(() -> questionService.create(teacher.getId(), request));
    }

    @Test
    @Transactional
    void createQuestionApiShouldReturnSuccess() throws Exception {
        SysUser teacher = sysUserMapper.selectOne(new LambdaQueryWrapper<SysUser>()
                .eq(SysUser::getUsername, "teacher01")
                .last("LIMIT 1"));
        Chapter chapter = chapterMapper.selectOne(new LambdaQueryWrapper<Chapter>()
                .eq(Chapter::getTeacherId, teacher.getId())
                .last("LIMIT 1"));

        String json = """
                {
                  "chapterId": %d,
                  "questionType": "SINGLE",
                  "difficulty": "MEDIUM",
                  "stem": "控制器测试题",
                  "optionA": "1",
                  "optionB": "2",
                  "optionC": "3",
                  "optionD": "4",
                  "correctAnswer": "B",
                  "analysis": "测试解析",
                  "score": 5
                }
                """.formatted(chapter.getId());

        mockMvc.perform(post("/api/teacher/questions")
                        .header("Authorization", "Bearer " + jwtUtils.generateToken(teacher.getId(), Constants.ROLE_TEACHER))
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(json))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.code").value(200));
    }
}
