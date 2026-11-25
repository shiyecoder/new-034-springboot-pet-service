package com.pet.funeral.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.pet.funeral.entity.SysOperationLog;
import org.apache.ibatis.annotations.Mapper;

/** 后台写操作审计日志 Mapper */
@Mapper
public interface SysOperationLogMapper extends BaseMapper<SysOperationLog> {
}
