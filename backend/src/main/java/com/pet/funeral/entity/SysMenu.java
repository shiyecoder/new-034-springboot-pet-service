package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 菜单表，按角色动态下发<br>对应表：sys_menu */
@Data
@TableName("sys_menu")
public class SysMenu {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 父菜单，0 为顶级 */
    private Long parentId;

    /** 菜单名称 */
    private String name;

    /** 前端路由 */
    private String path;

    /** 图标标识 */
    private String icon;

    /** 排序号 */
    private Integer sort;

    /** 1 显示 0 隐藏（菜单管理本身隐藏） */
    private Integer visible;

    /** 创建时间 */
    private LocalDateTime createTime;
}
