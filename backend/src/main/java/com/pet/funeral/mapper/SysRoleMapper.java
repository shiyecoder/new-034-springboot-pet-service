package com.pet.funeral.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.pet.funeral.entity.SysRole;
import org.apache.ibatis.annotations.Mapper;

/** 角色表，权限点用于前端按钮与菜单显隐 Mapper */
@Mapper
public interface SysRoleMapper extends BaseMapper<SysRole> {
}
