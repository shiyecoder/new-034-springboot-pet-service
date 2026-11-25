package com.pet.funeral.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.pet.funeral.entity.SysRoleMenu;
import org.apache.ibatis.annotations.Mapper;

/** 角色与菜单的关联 Mapper */
@Mapper
public interface SysRoleMenuMapper extends BaseMapper<SysRoleMenu> {
}
