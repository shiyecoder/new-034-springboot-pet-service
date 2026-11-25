package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** 纪念品：骨灰饰品、爪印定制等<br>对应表：memorial_goods */
@Data
@TableName("memorial_goods")
public class MemorialGoods {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 名称 */
    private String name;

    /** 分类 */
    private String category;

    /** 价格 */
    private BigDecimal price;

    /** 图片 */
    private String cover;

    /** 说明 */
    private String description;

    /** 库存 */
    private Integer stock;

    /** 销量 */
    private Integer sales;

    /** 1 上架 0 下架 */
    private Integer status;

    /** 创建时间 */
    private LocalDateTime createTime;

    /** 更新时间 */
    private LocalDateTime updateTime;
}
