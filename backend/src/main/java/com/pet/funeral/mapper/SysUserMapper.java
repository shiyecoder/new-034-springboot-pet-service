package com.pet.funeral.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.pet.funeral.entity.SysUser;
import org.apache.ibatis.annotations.Mapper;

/** 统一账号表，role_code 区分管理员/服务专员/火化师/宠主 Mapper */
@Mapper
public interface SysUserMapper extends BaseMapper<SysUser> {
}
