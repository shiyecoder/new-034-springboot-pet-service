package com.pet.funeral.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.pet.funeral.entity.SysMenu;
import org.apache.ibatis.annotations.Mapper;

/** 菜单表，按角色动态下发 Mapper */
@Mapper
public interface SysMenuMapper extends BaseMapper<SysMenu> {
}
