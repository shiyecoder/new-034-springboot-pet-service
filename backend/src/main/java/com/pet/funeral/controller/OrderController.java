package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.pet.funeral.common.BizException;
import com.pet.funeral.common.PageResult;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.config.OpLog;
import com.pet.funeral.entity.ServiceOrder;
import com.pet.funeral.mapper.ServiceOrderMapper;
import com.pet.funeral.service.OrderService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.*;

/**
 * 服务订单。四类角色看到的范围不同：
 * - 宠主：只看自己的单
 * - 服务专员：待接单池 + 自己名下的单
 * - 火化师：已接送待火化的单
 * - 管理员：全部
 */
@RestController
@RequestMapping("/api/order")
public class OrderController {

    @Autowired private ServiceOrderMapper mapper;
    @Autowired private OrderService service;

    @GetMapping("/list")
    public Result<PageResult<Map<String, Object>>> list(@RequestParam(defaultValue = "1") long page,
                                                        @RequestParam(defaultValue = "10") long size,
                                                        @RequestParam(required = false) Integer status,
                                                        @RequestParam(required = false) Integer serviceType,
                                                        @RequestParam(required = false) String keyword,
                                                        @RequestParam(required = false) String scope) {
        QueryWrapper<ServiceOrder> w = new QueryWrapper<>();
        if (UserContext.isOwner()) {
            w.eq("owner_id", UserContext.id());
        } else if (UserContext.isStaff()) {
            // scope=mine 只看自己接的；否则看「待接单 + 自己的」
            if ("mine".equals(scope)) w.eq("staff_id", UserContext.id());
            else w.and(q -> q.eq("status", 0).or().eq("staff_id", UserContext.id()));
        } else if (UserContext.isCremator()) {
            // 火化师只关心已接送（待火化）与已火化（补录录像 / 查编号）
            if ("pending".equals(scope)) w.eq("status", 2);
            else if ("done".equals(scope)) w.in("status", 3, 4);
            else w.in("status", 2, 3, 4);
        }
        if (status != null) w.eq("status", status);
        if (serviceType != null) w.eq("service_type", serviceType);
        if (keyword != null && !keyword.isEmpty()) w.like("order_no", keyword);
        w.orderByDesc("create_time");

        Page<ServiceOrder> p = mapper.selectPage(new Page<>(page, Math.min(size, 100)), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (ServiceOrder o : p.getRecords()) rows.add(service.view(o));
        return Result.ok(PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize()));
    }

    @GetMapping("/{id}")
    public Result<Map<String, Object>> detail(@PathVariable Long id) {
        ServiceOrder o = service.require(id);
        if (UserContext.isOwner() && !Objects.equals(o.getOwnerId(), UserContext.id())) {
            throw new BizException(403, "无权查看他人订单");
        }
        return Result.ok(service.view(o));
    }

    /** 下单（宠主）；后台也可代客下单 */
    @PostMapping
    @OpLog(module = "服务订单", action = "创建预约订单")
    public Result<Map<String, Object>> create(@RequestBody Map<String, Object> body) {
        Long ownerId = UserContext.id();
        if (!UserContext.isOwner() && body.get("ownerId") != null) {
            ownerId = Long.valueOf(String.valueOf(body.get("ownerId")));
        }
        ServiceOrder o = service.create(ownerId, body);
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("id", o.getId());
        data.put("orderNo", o.getOrderNo());
        data.put("amount", o.getAmount());
        return Result.ok(data);
    }

    @PutMapping("/{id}/accept")
    @OpLog(module = "服务订单", action = "专员接单")
    public Result<Void> accept(@PathVariable Long id) {
        UserContext.requireRole("staff", "admin");
        service.accept(id, UserContext.id());
        return Result.ok();
    }

    @PutMapping("/{id}/assign")
    @OpLog(module = "服务订单", action = "派单")
    public Result<Void> assign(@PathVariable Long id, @RequestBody Map<String, Object> body) {
        UserContext.requireRole("admin");
        Object staffId = body.get("staffId");
        if (staffId == null) throw new BizException("请选择服务专员");
        service.assign(id, Long.valueOf(String.valueOf(staffId)));
        return Result.ok();
    }

    @PutMapping("/{id}/pickup")
    @OpLog(module = "服务订单", action = "接送登记")
    public Result<Void> pickup(@PathVariable Long id) {
        UserContext.requireRole("staff", "admin");
        service.pickup(id, UserContext.isStaff() ? UserContext.id() : null);
        return Result.ok();
    }

    @PutMapping("/{id}/complete")
    @OpLog(module = "服务订单", action = "确认完成")
    public Result<Void> complete(@PathVariable Long id) {
        UserContext.requireRole("admin", "staff");
        service.complete(id);
        return Result.ok();
    }

    /** 首页订单数按状态汇总（管理端首页统计卡用） */
    @GetMapping("/count-by-status")
    public Result<Map<String, Object>> countByStatus() {
        Map<String, Object> m = new LinkedHashMap<>();
        for (int i = 0; i <= 4; i++) {
            m.put(String.valueOf(i), mapper.selectCount(new QueryWrapper<ServiceOrder>().eq("status", i)));
        }
        return Result.ok(m);
    }
}
