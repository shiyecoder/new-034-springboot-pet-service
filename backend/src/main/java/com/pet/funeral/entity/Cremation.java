package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 火化过程与骨灰编号<br>对应表：cremation */
@Data
@TableName("cremation")
public class Cremation {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 订单 */
    private Long orderId;

    /** 火化师 */
    private Long crematorId;

    /** 开始时间 */
    private LocalDateTime startTime;

    /** 结束时间 */
    private LocalDateTime endTime;

    /** 骨灰编号（唯一） */
    private String ashNo;

    /** 过程视频 */
    private String videoUrl;

    /** 炉位 */
    private String furnaceNo;

    /** 备注 */
    private String remark;

    /** 创建时间 */
    private LocalDateTime createTime;

    /** 更新时间 */
    private LocalDateTime updateTime;

    /** 逻辑删除 */
    private Integer deleted;
}
