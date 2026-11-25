package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.pet.funeral.common.PageResult;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.config.OpLog;
import com.pet.funeral.entity.RemindLog;
import com.pet.funeral.mapper.RemindLogMapper;
import com.pet.funeral.service.RemindScheduler;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.LinkedHashMap;
import java.util.Map;

/** 提醒记录（纪念日、寄存到期） */
@RestController
@RequestMapping("/api/remind")
public class RemindController {

    @Autowired private RemindLogMapper mapper;
    @Autowired private RemindScheduler scheduler;

    @GetMapping("/list")
    public Result<PageResult<RemindLog>> list(@RequestParam(defaultValue = "1") long page,
                                              @RequestParam(defaultValue = "10") long size,
                                              @RequestParam(required = false) Integer remindType,
                                              @RequestParam(required = false) Integer status) {
        QueryWrapper<RemindLog> w = new QueryWrapper<>();
        if (UserContext.isOwner()) w.eq("owner_id", UserContext.id());
        if (remindType != null) w.eq("remind_type", remindType);
        if (status != null) w.eq("status", status);
        w.orderByDesc("remind_date").orderByDesc("id");
        Page<RemindLog> p = mapper.selectPage(new Page<>(page, Math.min(size, 100)), w);
        return Result.ok(PageResult.of(p));
    }

    /** 手动触发扫描（管理端按钮，方便演示，不必等到次日 08:00） */
    @PostMapping("/scan")
    @OpLog(module = "提醒管理", action = "手动扫描提醒")
    public Result<Map<String, Object>> scan() {
        UserContext.requireRole("admin");
        int n = scheduler.scan();
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("added", n);
        m.put("date", scheduler.todayText());
        return Result.ok(m);
    }

    @PutMapping("/{id}/send")
    @OpLog(module = "提醒管理", action = "标记已发送")
    public Result<Void> send(@PathVariable Long id) {
        UserContext.requireRole("admin");
        RemindLog r = new RemindLog();
        r.setId(id);
        r.setStatus(1);
        mapper.updateById(r);
        return Result.ok();
    }
}
