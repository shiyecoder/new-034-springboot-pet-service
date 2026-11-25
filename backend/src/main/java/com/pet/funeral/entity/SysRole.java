package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 角色表，权限点用于前端按钮与菜单显隐<br>对应表：sys_role */
@Data
@TableName("sys_role")
public class SysRole {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 角色编码 */
    private String code;

    /** 角色名称 */
    private String name;

    /** 权限点 JSON 数组 */
    private String permissions;

    /** 备注 */
    private String remark;

    /** 创建时间 */
    private LocalDateTime createTime;
}
