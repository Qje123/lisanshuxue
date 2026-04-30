package com.xxx.discretelearning.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.xxx.discretelearning.entity.Question;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface QuestionMapper extends BaseMapper<Question> {
}
