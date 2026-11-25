package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.pet.funeral.common.BizException;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.config.OpLog;
import com.pet.funeral.entity.ServiceItem;
import com.pet.funeral.mapper.ServiceItemMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.List;

/** 服务项目与定价（管理员维护，前台展示上架项） */
@RestController
@RequestMapping("/api/service-item")
public class ServiceItemController {

    @Autowired private ServiceItemMapper mapper;

    @GetMapping("/list")
    public Result<List<ServiceItem>> list(@RequestParam(required = false) Integer serviceType,
                                          @RequestParam(required = false) Integer status) {
        QueryWrapper<ServiceItem> w = new QueryWrapper<>();
        if (serviceType != null) w.eq("service_type", serviceType);
        // 非管理员只看上架项目
        if (!UserContext.isAdmin()) w.eq("status", 1);
        else if (status != null) w.eq("status", status);
        w.orderByAsc("service_type").orderByAsc("price");
        return Result.ok(mapper.selectList(w));
    }

    @PostMapping
    @OpLog(module = "服务定价", action = "新增服务项目")
    public Result<ServiceItem> add(@RequestBody ServiceItem body) {
        UserContext.requireRole("admin");
        if (body.getName() == null || body.getName().trim().isEmpty()) throw new BizException("请填写项目名称");
        if (body.getPrice() == null) throw new BizException("请填写价格");
        if (body.getStatus() == null) body.setStatus(1);
        if (body.getCover() == null || body.getCover().isEmpty()) body.setCover("/uploads/seed/service/01.jpg");
        body.setCreateTime(LocalDateTime.now());
        mapper.insert(body);
        return Result.ok(body);
    }

    @PutMapping("/{id}")
    @OpLog(module = "服务定价", action = "修改服务项目")
    public Result<Void> update(@PathVariable Long id, @RequestBody ServiceItem body) {
        UserContext.requireRole("admin");
        body.setId(id);
        body.setUpdateTime(LocalDateTime.now());
        mapper.updateById(body);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "服务定价", action = "删除服务项目")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("admin");
        mapper.deleteById(id);
        return Result.ok();
    }
}
