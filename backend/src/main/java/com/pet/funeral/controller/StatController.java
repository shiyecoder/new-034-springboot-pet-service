package com.pet.funeral.controller;

import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.service.StatService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/** 统计接口：管理端看板 + 各角色工作台 */
@RestController
@RequestMapping("/api/stat")
public class StatController {

    @Autowired private StatService statService;

    @GetMapping("/dashboard")
    public Result<Map<String, Object>> dashboard() {
        UserContext.requireRole("admin");
        return Result.ok(statService.dashboard());
    }

    /** 服务专员 / 火化师 / 宠主 各自的工作台数字 */
    @GetMapping("/workbench")
    public Result<Map<String, Object>> workbench() {
        return Result.ok(statService.workbench(UserContext.id(), UserContext.role()));
    }
}
