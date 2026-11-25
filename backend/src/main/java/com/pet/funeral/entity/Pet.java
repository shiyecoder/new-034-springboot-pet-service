package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

/** 离世宠物的档案<br>对应表：pet */
@Data
@TableName("pet")
public class Pet {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 宠主 */
    private Long ownerId;

    /** 宠物名 */
    private String name;

    /** 种类：犬/猫/其他 */
    private String species;

    /** 品种 */
    private String breed;

    /** 生日 */
    private LocalDate birthDate;

    /** 离世日期 */
    private LocalDate passDate;

    /** 体重 kg */
    private BigDecimal weight;

    /** 照片地址 */
    private String photo;

    /** 备注（遗物、性格等） */
    private String remark;

    /** 创建时间 */
    private LocalDateTime createTime;

    /** 更新时间 */
    private LocalDateTime updateTime;

    /** 逻辑删除 */
    private Integer deleted;
}
