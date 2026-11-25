package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

/** 骨灰寄存位与到期时间<br>对应表：ash_storage */
@Data
@TableName("ash_storage")
public class AshStorage {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 寄存单号 */
    private String storageNo;

    /** 火化记录 */
    private Long cremationId;

    /** 寄存位 */
    private String position;

    /** 开始日期 */
    private LocalDate startDate;

    /** 到期日期 */
    private LocalDate expireDate;

    /** 费用 */
    private BigDecimal fee;

    /** 1 寄存中 2 已取走 3 已到期 */
    private Integer status;

    /** 已提醒次数（逾期 90 天需两次通知） */
    private Integer remindCount;

    /** 备注 */
    private String remark;

    /** 创建时间 */
    private LocalDateTime createTime;

    /** 更新时间 */
    private LocalDateTime updateTime;

    /** 逻辑删除 */
    private Integer deleted;
}
