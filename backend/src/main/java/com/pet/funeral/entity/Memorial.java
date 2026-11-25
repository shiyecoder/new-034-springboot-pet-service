package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 纪念页，情感载体<br>对应表：memorial */
@Data
@TableName("memorial")
public class Memorial {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 宠物 */
    private Long petId;

    /** 宠主 */
    private Long ownerId;

    /** 纪念页标题 */
    private String title;

    /** 照片路径，逗号分隔 */
    private String photos;

    /** 主人寄语 */
    private String message;

    /** 是否提醒 1 是 0 否 */
    private Integer anniversaryRemind;

    /** 1 公开 0 私密 */
    private Integer visibility;

    /** 访问量 */
    private Integer viewCount;

    /** 创建时间 */
    private LocalDateTime createTime;

    /** 更新时间 */
    private LocalDateTime updateTime;

    /** 逻辑删除 */
    private Integer deleted;
}
