package com.pet.funeral.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.pet.funeral.entity.RemindLog;
import org.apache.ibatis.annotations.Mapper;

/** 纪念日与寄存到期提醒记录 Mapper */
@Mapper
public interface RemindLogMapper extends BaseMapper<RemindLog> {
}
