package com.xxx.discretelearning.service;

import com.xxx.discretelearning.vo.TeacherExamRecordDetailVO;
import com.xxx.discretelearning.vo.TeacherExamRecordVO;
import com.xxx.discretelearning.vo.TeacherExamStatisticsVO;

import java.util.List;

public interface TeacherExamResultService {

    List<TeacherExamRecordVO> listPaperExamResults(Long teacherId, Long paperId);

    TeacherExamRecordDetailVO getRecordDetail(Long teacherId, Long recordId);

    TeacherExamStatisticsVO getPaperStatistics(Long teacherId, Long paperId);
}
