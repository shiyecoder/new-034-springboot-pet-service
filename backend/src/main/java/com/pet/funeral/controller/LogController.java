package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.pet.funeral.common.PageResult;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.entity.SysOperationLog;
import com.pet.funeral.mapper.SysOperationLogMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

/** 操作日志查询（仅管理员） */
@RestController
@RequestMapping("/api/log")
public class LogController {

    @Autowired private SysOperationLogMapper mapper;

    @GetMapping("/list")
    public Result<PageResult<SysOperationLog>> list(@RequestParam(defaultValue = "1") long page,
                                                    @RequestParam(defaultValue = "10") long size,
                                                    @RequestParam(required = false) String module,
                                                    @RequestParam(required = false) String keyword) {
        UserContext.requireRole("admin");
        QueryWrapper<SysOperationLog> w = new QueryWrapper<>();
        if (module != null && !module.isEmpty()) w.eq("module", module);
        if (keyword != null && !keyword.isEmpty()) w.like("action", keyword);
        w.orderByDesc("id");
        Page<SysOperationLog> p = mapper.selectPage(new Page<>(page, Math.min(size, 100)), w);
        return Result.ok(PageResult.of(p));
    }
}
