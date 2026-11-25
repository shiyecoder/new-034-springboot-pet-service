package com.pet.funeral.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.pet.funeral.entity.SysNotice;
import org.apache.ibatis.annotations.Mapper;

/** 站内公告，支持按角色定向推送 Mapper */
@Mapper
public interface SysNoticeMapper extends BaseMapper<SysNotice> {
}
