package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 站内公告，支持按角色定向推送<br>对应表：sys_notice */
@Data
@TableName("sys_notice")
public class SysNotice {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 标题 */
    private String title;

    /** 正文 */
    private String content;

    /** 目标角色，空表示全体 */
    private String targetRole;

    /** 0 草稿 1 已发布 2 已下线 */
    private Integer publishStatus;

    /** 发布时间 */
    private LocalDateTime publishAt;

    /** 创建人 */
    private Long createBy;

    /** 创建时间 */
    private LocalDateTime createTime;
}
