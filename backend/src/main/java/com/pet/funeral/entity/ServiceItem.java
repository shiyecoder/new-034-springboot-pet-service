package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** 服务项目与定价<br>对应表：service_item */
@Data
@TableName("service_item")
public class ServiceItem {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 项目名称 */
    private String name;

    /** 1 单独火化 2 集体火化 3 仅接送 */
    private Integer serviceType;

    /** 价格 */
    private BigDecimal price;

    /** 预计时长（分钟） */
    private Integer durationMin;

    /** 说明 */
    private String description;

    /** 封面图 */
    private String cover;

    /** 1 上架 0 下架 */
    private Integer status;

    /** 创建时间 */
    private LocalDateTime createTime;

    /** 更新时间 */
    private LocalDateTime updateTime;
}
