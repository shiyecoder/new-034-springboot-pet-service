package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** 一次殡葬服务的安排<br>对应表：service_order */
@Data
@TableName("service_order")
public class ServiceOrder {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 订单号 */
    private String orderNo;

    /** 宠物 */
    private Long petId;

    /** 宠主 */
    private Long ownerId;

    /** 1 单独火化 2 集体火化 3 仅接送 */
    private Integer serviceType;

    /** 服务项目 */
    private Long itemId;

    /** 接送地址 */
    private String pickupAddress;

    /** 预约时间 */
    private LocalDateTime appointTime;

    /** 金额 */
    private BigDecimal amount;

    /** 0 待接单 1 已接单 2 已接送 3 已火化 4 已完成 */
    private Integer status;

    /** 接单专员 */
    private Long staffId;

    /** 接单时间 */
    private LocalDateTime acceptTime;

    /** 接送时间 */
    private LocalDateTime pickupTime;

    /** 完成时间 */
    private LocalDateTime finishTime;

    /** 宠主备注 */
    private String remark;

    /** 创建时间 */
    private LocalDateTime createTime;

    /** 更新时间 */
    private LocalDateTime updateTime;

    /** 逻辑删除 */
    private Integer deleted;
}
