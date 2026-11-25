package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDate;
import java.time.LocalDateTime;

/** 纪念日与寄存到期提醒记录<br>对应表：remind_log */
@Data
@TableName("remind_log")
public class RemindLog {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 1 生日 2 忌日 3 寄存到期 */
    private Integer remindType;

    /** 关联对象 ID */
    private Long targetId;

    /** 对象名称 */
    private String targetName;

    /** 接收宠主 */
    private Long ownerId;

    /** 提醒日期 */
    private LocalDate remindDate;

    /** 提醒内容 */
    private String content;

    /** 渠道：站内/短信 */
    private String channel;

    /** 0 待发送 1 已发送 */
    private Integer status;

    /** 创建时间 */
    private LocalDateTime createTime;
}
