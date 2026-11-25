package com.pet.funeral.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/** 后台写操作审计日志<br>对应表：sys_operation_log */
@Data
@TableName("sys_operation_log")
public class SysOperationLog {

    @TableId(type = IdType.AUTO)
    /** 主键 */
    private Long id;

    /** 操作人 */
    private Long operatorId;

    /** 操作人姓名 */
    private String operatorName;

    /** 模块名 */
    private String module;

    /** 操作描述 */
    private String action;

    /** 请求地址 */
    private String requestUri;

    /** 请求方法 */
    private String requestMethod;

    /** 入参快照（脱敏截断） */
    private String params;

    /** 客户端 IP */
    private String ip;

    /** 耗时毫秒 */
    private Integer costMs;

    /** 发生时间 */
    private LocalDateTime createTime;
}
