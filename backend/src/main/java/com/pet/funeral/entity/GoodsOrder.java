package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** 纪念品定制订单<br>对应表：goods_order */
@Data
@TableName("goods_order")
public class GoodsOrder {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 订单号 */
    private String orderNo;

    /** 纪念品 */
    private Long goodsId;

    /** 宠主 */
    private Long ownerId;

    /** 关联宠物 */
    private Long petId;

    /** 数量 */
    private Integer quantity;

    /** 金额 */
    private BigDecimal amount;

    /** 0 待确认 1 制作中 2 已发货 3 已完成 */
    private Integer status;

    /** 定制要求 */
    private String remark;

    /** 创建时间 */
    private LocalDateTime createTime;

    /** 更新时间 */
    private LocalDateTime updateTime;

    /** 逻辑删除 */
    private Integer deleted;
}
