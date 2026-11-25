package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;


/** 角色与菜单的关联<br>对应表：sys_role_menu */
@Data
@TableName("sys_role_menu")
public class SysRoleMenu {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 角色 */
    private Long roleId;

    /** 菜单 */
    private Long menuId;
}
