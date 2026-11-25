package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.pet.funeral.common.BizException;
import com.pet.funeral.common.PageResult;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.config.OpLog;
import com.pet.funeral.entity.*;
import com.pet.funeral.mapper.*;
import com.pet.funeral.service.OrderService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.*;

/**
 * 骨灰寄存。
 *
 * 业务规则：
 * 1) 只有「单独火化」才有骨灰可寄存，集体火化不提供骨灰；
 * 2) 寄存位在「寄存中」状态下唯一，不允许两位骨灰占同一格；
 * 3) 到期前 30 天提醒（RemindScheduler 每天扫描），逾期 90 天按无主处理，需两次通知。
 */
@RestController
@RequestMapping("/api/storage")
public class StorageController {

    @Autowired private AshStorageMapper mapper;
    @Autowired private CremationMapper cremationMapper;
    @Autowired private ServiceOrderMapper orderMapper;
    @Autowired private PetMapper petMapper;
    @Autowired private SysUserMapper userMapper;
    @Autowired private OrderService orderService;

    /** 寄存费单价：每月 80 元 */
    private static final BigDecimal MONTH_FEE = new BigDecimal("80.00");

    @GetMapping("/list")
    public Result<PageResult<Map<String, Object>>> list(@RequestParam(defaultValue = "1") long page,
                                                        @RequestParam(defaultValue = "10") long size,
                                                        @RequestParam(required = false) Integer status,
                                                        @RequestParam(required = false) String keyword) {
        QueryWrapper<AshStorage> w = new QueryWrapper<>();
        if (status != null) w.eq("status", status);
        if (keyword != null && !keyword.isEmpty()) {
            w.and(q -> q.like("storage_no", keyword).or().like("position", keyword));
        }
        // 宠主只看自己宠物的寄存
        if (UserContext.isOwner()) {
            List<Long> ids = ownerCremationIds(UserContext.id());
            if (ids.isEmpty()) return Result.ok(PageResult.of(new ArrayList<>(), 0, page, size));
            w.in("cremation_id", ids);
        }
        w.orderByAsc("expire_date");
        Page<AshStorage> p = mapper.selectPage(new Page<>(page, Math.min(size, 100)), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        LocalDate today = LocalDate.now();
        for (AshStorage s : p.getRecords()) rows.add(view(s, today));
        return Result.ok(PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize()));
    }

    @PostMapping
    @Transactional
    @OpLog(module = "骨灰寄存", action = "办理寄存")
    public Result<Map<String, Object>> add(@RequestBody Map<String, Object> body) {
        UserContext.requireRole("admin", "staff");
        Long cremationId = longOf(body.get("cremationId"));
        if (cremationId == null) throw new BizException("请选择火化记录");
        Cremation c = cremationMapper.selectById(cremationId);
        if (c == null) throw new BizException(404, "火化记录不存在");
        ServiceOrder o = orderService.require(c.getOrderId());
        if (o.getServiceType() != null && o.getServiceType() == 2) {
            throw new BizException("集体火化不提供骨灰，不能办理寄存（需求文档 3.4 第 1 条）");
        }
        if (mapper.selectCount(new QueryWrapper<AshStorage>().eq("cremation_id", cremationId)) > 0) {
            throw new BizException("该火化记录已办理过寄存");
        }
        String position = str(body.get("position"));
        if (position.isEmpty()) throw new BizException("请填写寄存位");
        if (mapper.selectCount(new QueryWrapper<AshStorage>()
                .eq("position", position).eq("status", 1)) > 0) {
            throw new BizException("寄存位 " + position + " 已被占用");
        }
        Integer months = intOf(body.get("months"));
        if (months == null || months < 1) months = 12;
        LocalDate start = LocalDate.now();
        LocalDate expire = start.plusMonths(months);

        AshStorage s = new AshStorage();
        s.setStorageNo(nextNo());
        s.setCremationId(cremationId);
        s.setPosition(position);
        s.setStartDate(start);
        s.setExpireDate(expire);
        s.setFee(MONTH_FEE.multiply(new BigDecimal(months)));
        s.setStatus(1);
        s.setRemindCount(0);
        s.setRemark(str(body.get("remark")));
        s.setCreateTime(LocalDateTime.now());
        mapper.insert(s);

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("id", s.getId());
        data.put("storageNo", s.getStorageNo());
        data.put("expireDate", s.getExpireDate());
        data.put("fee", s.getFee());
        return Result.ok(data);
    }

    /** 续费：在原到期日基础上顺延 */
    @PutMapping("/{id}/renew")
    @OpLog(module = "骨灰寄存", action = "寄存续费")
    public Result<Void> renew(@PathVariable Long id, @RequestBody Map<String, Object> body) {
        UserContext.requireRole("admin", "staff");
        AshStorage s = mapper.selectById(id);
        if (s == null) throw new BizException(404, "寄存记录不存在");
        Integer months = intOf(body.get("months"));
        if (months == null || months < 1) throw new BizException("请填写续费月数");
        LocalDate base = s.getExpireDate() == null ? LocalDate.now() : s.getExpireDate();
        AshStorage upd = new AshStorage();
        upd.setId(id);
        upd.setExpireDate(base.plusMonths(months));
        upd.setFee((s.getFee() == null ? BigDecimal.ZERO : s.getFee())
                .add(MONTH_FEE.multiply(new BigDecimal(months))));
        upd.setStatus(1);
        upd.setRemindCount(0);
        upd.setUpdateTime(LocalDateTime.now());
        mapper.updateById(upd);
        return Result.ok();
    }

    /** 取走骨灰 */
    @PutMapping("/{id}/take")
    @OpLog(module = "骨灰寄存", action = "骨灰取走")
    public Result<Void> take(@PathVariable Long id) {
        UserContext.requireRole("admin", "staff");
        AshStorage s = mapper.selectById(id);
        if (s == null) throw new BizException(404, "寄存记录不存在");
        if (s.getStatus() != null && s.getStatus() == 2) throw new BizException("该骨灰已取走");
        AshStorage upd = new AshStorage();
        upd.setId(id);
        upd.setStatus(2);
        upd.setUpdateTime(LocalDateTime.now());
        mapper.updateById(upd);
        return Result.ok();
    }

    /** 到期预警列表（管理端首页与寄存页共用） */
    @GetMapping("/expiring")
    public Result<List<Map<String, Object>>> expiring(@RequestParam(defaultValue = "30") int days) {
        LocalDate today = LocalDate.now();
        List<AshStorage> list = mapper.selectList(new QueryWrapper<AshStorage>()
                .eq("status", 1)
                .le("expire_date", today.plusDays(days))
                .orderByAsc("expire_date"));
        List<Map<String, Object>> rows = new ArrayList<>();
        for (AshStorage s : list) rows.add(view(s, today));
        return Result.ok(rows);
    }

    private List<Long> ownerCremationIds(Long ownerId) {
        List<ServiceOrder> orders = orderMapper.selectList(new QueryWrapper<ServiceOrder>()
                .eq("owner_id", ownerId).select("id"));
        if (orders.isEmpty()) return new ArrayList<>();
        List<Long> oids = new ArrayList<>();
        for (ServiceOrder o : orders) oids.add(o.getId());
        List<Cremation> cs = cremationMapper.selectList(new QueryWrapper<Cremation>().in("order_id", oids));
        List<Long> ids = new ArrayList<>();
        for (Cremation c : cs) ids.add(c.getId());
        return ids;
    }

    private Map<String, Object> view(AshStorage s, LocalDate today) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", s.getId());
        m.put("storageNo", s.getStorageNo());
        m.put("cremationId", s.getCremationId());
        m.put("position", s.getPosition());
        m.put("startDate", s.getStartDate());
        m.put("expireDate", s.getExpireDate());
        m.put("fee", s.getFee());
        m.put("status", s.getStatus());
        m.put("remindCount", s.getRemindCount());
        m.put("remark", s.getRemark());
        m.put("createTime", s.getCreateTime());
        if (s.getExpireDate() != null) {
            long left = java.time.temporal.ChronoUnit.DAYS.between(today, s.getExpireDate());
            m.put("daysLeft", left);
            // 逾期超过 90 天视为可按无主处理（需求文档 3.4 第 3 条）
            m.put("overdue", left < 0);
            m.put("ownerlessCandidate", left < -90);
        }
        Cremation c = s.getCremationId() == null ? null : cremationMapper.selectById(s.getCremationId());
        if (c != null) {
            m.put("ashNo", c.getAshNo());
            ServiceOrder o = c.getOrderId() == null ? null : orderMapper.selectById(c.getOrderId());
            if (o != null) {
                m.put("orderNo", o.getOrderNo());
                Pet pet = o.getPetId() == null ? null : petMapper.selectById(o.getPetId());
                m.put("petName", pet == null ? "" : pet.getName());
                m.put("petPhoto", pet == null ? "" : pet.getPhoto());
                SysUser owner = o.getOwnerId() == null ? null : userMapper.selectById(o.getOwnerId());
                m.put("ownerName", owner == null ? "" : owner.getRealName());
                m.put("ownerPhone", owner == null ? "" : owner.getPhone());
            }
        }
        return m;
    }

    private String nextNo() {
        Long n = mapper.selectCount(new QueryWrapper<>());
        return "S" + String.format("%05d", (n == null ? 0 : n) + 1);
    }

    private Long longOf(Object o) {
        if (o == null || String.valueOf(o).isEmpty()) return null;
        return Long.valueOf(String.valueOf(o));
    }

    private Integer intOf(Object o) {
        if (o == null || String.valueOf(o).isEmpty()) return null;
        return Integer.valueOf(String.valueOf(o));
    }

    private String str(Object o) { return o == null ? "" : String.valueOf(o).trim(); }
}
