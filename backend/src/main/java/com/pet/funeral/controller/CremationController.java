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

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;

/**
 * 火化登记。
 *
 * 关键业务规则（需求文档 3.4）：
 * 1) 单独火化必须上传过程视频 —— 登记时可先空着（现场先火化后补录像），但订单完成前必须补上；
 * 2) 骨灰编号唯一，与火化记录一一对应 —— 入库前查重；
 * 3) 集体火化不提供骨灰 —— 集体单只生成批次号（G-开头），且不允许建寄存。
 */
@RestController
@RequestMapping("/api/cremation")
public class CremationController {

    @Autowired private CremationMapper mapper;
    @Autowired private ServiceOrderMapper orderMapper;
    @Autowired private PetMapper petMapper;
    @Autowired private SysUserMapper userMapper;
    @Autowired private OrderService orderService;

    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("yyyyMMdd");
    private static final DateTimeFormatter TS = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm");

    @GetMapping("/list")
    public Result<PageResult<Map<String, Object>>> list(@RequestParam(defaultValue = "1") long page,
                                                        @RequestParam(defaultValue = "10") long size,
                                                        @RequestParam(required = false) String keyword,
                                                        @RequestParam(required = false) String ashNo) {
        QueryWrapper<Cremation> w = new QueryWrapper<>();
        if (UserContext.isCremator()) w.eq("cremator_id", UserContext.id());
        if (keyword != null && !keyword.isEmpty()) w.like("ash_no", keyword);
        if (ashNo != null && !ashNo.isEmpty()) w.eq("ash_no", ashNo);
        w.orderByDesc("start_time");
        Page<Cremation> p = mapper.selectPage(new Page<>(page, Math.min(size, 100)), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Cremation c : p.getRecords()) rows.add(view(c));
        return Result.ok(PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize()));
    }

    @GetMapping("/{id}")
    public Result<Map<String, Object>> detail(@PathVariable Long id) {
        Cremation c = mapper.selectById(id);
        if (c == null) throw new BizException(404, "火化记录不存在");
        return Result.ok(view(c));
    }

    /** 火化登记：火化师在订单「已接送」后录入开始时间、炉位与骨灰编号 */
    @PostMapping
    @Transactional
    @OpLog(module = "火化登记", action = "新增火化登记")
    public Result<Map<String, Object>> add(@RequestBody Map<String, Object> body) {
        UserContext.requireRole("cremator", "admin");
        Long orderId = longOf(body.get("orderId"));
        if (orderId == null) throw new BizException("请选择订单");
        ServiceOrder o = orderService.require(orderId);
        if (o.getStatus() < 2) throw new BizException("订单尚未完成接送，不能登记火化");
        if (o.getStatus() >= 3) throw new BizException("该订单已登记过火化");
        if (mapper.selectCount(new QueryWrapper<Cremation>().eq("order_id", orderId)) > 0) {
            throw new BizException("该订单已有火化记录");
        }

        LocalDateTime start = dateTimeOf(body.get("startTime"));
        if (start == null) start = LocalDateTime.now();
        LocalDateTime end = dateTimeOf(body.get("endTime"));
        if (end != null && end.isBefore(start)) throw new BizException("结束时间不能早于开始时间");

        // 集体火化不提供骨灰：只生成批次号；单独火化/仅接送可自填编号
        String ashNo = str(body.get("ashNo"));
        boolean group = o.getServiceType() != null && o.getServiceType() == 2;
        if (group) {
            ashNo = nextGroupNo();
        } else {
            if (ashNo.isEmpty()) ashNo = nextAshNo();
            if (mapper.selectCount(new QueryWrapper<Cremation>().eq("ash_no", ashNo)) > 0) {
                throw new BizException("骨灰编号 " + ashNo + " 已存在，编号必须唯一");
            }
        }

        String video = str(body.get("videoUrl"));
        if (o.getServiceType() != null && o.getServiceType() == 1 && video.isEmpty()) {
            // 允许先登记后补录，这里只提示不阻断；完成订单前会强制校验
            video = "";
        }

        Cremation c = new Cremation();
        c.setOrderId(orderId);
        c.setCrematorId(UserContext.id());
        c.setStartTime(start);
        c.setEndTime(end);
        c.setAshNo(ashNo);
        c.setVideoUrl(video.isEmpty() ? null : video);
        c.setFurnaceNo(str(body.getOrDefault("furnaceNo", "1 号炉")));
        c.setRemark(str(body.get("remark")));
        c.setCreateTime(LocalDateTime.now());
        mapper.insert(c);

        // 有结束时间视为火化完成，订单推进到「已火化」
        if (end != null) {
            ServiceOrder upd = new ServiceOrder();
            upd.setId(orderId);
            upd.setStatus(3);
            upd.setUpdateTime(LocalDateTime.now());
            orderMapper.updateById(upd);
        }

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("id", c.getId());
        data.put("ashNo", c.getAshNo());
        data.put("groupCremation", group);
        return Result.ok(data);
    }

    /** 结束火化：补结束时间，订单进入「已火化」 */
    @PutMapping("/{id}/finish")
    @Transactional
    @OpLog(module = "火化登记", action = "结束火化")
    public Result<Void> finish(@PathVariable Long id, @RequestBody(required = false) Map<String, Object> body) {
        UserContext.requireRole("cremator", "admin");
        Cremation c = mapper.selectById(id);
        if (c == null) throw new BizException(404, "火化记录不存在");
        LocalDateTime end = body == null ? null : dateTimeOf(body.get("endTime"));
        if (end == null) end = LocalDateTime.now();
        if (c.getStartTime() != null && end.isBefore(c.getStartTime())) {
            throw new BizException("结束时间不能早于开始时间");
        }
        Cremation upd = new Cremation();
        upd.setId(id);
        upd.setEndTime(end);
        upd.setUpdateTime(LocalDateTime.now());
        mapper.updateById(upd);

        ServiceOrder o = orderService.require(c.getOrderId());
        if (o.getStatus() == 2) {
            ServiceOrder ou = new ServiceOrder();
            ou.setId(o.getId());
            ou.setStatus(3);
            ou.setUpdateTime(LocalDateTime.now());
            orderMapper.updateById(ou);
        }
        return Result.ok();
    }

    /** 补录过程视频（单独火化必填） */
    @PutMapping("/{id}/video")
    @OpLog(module = "火化登记", action = "上传过程视频")
    public Result<Void> video(@PathVariable Long id, @RequestBody Map<String, Object> body) {
        UserContext.requireRole("cremator", "admin");
        Cremation c = mapper.selectById(id);
        if (c == null) throw new BizException(404, "火化记录不存在");
        String url = str(body.get("videoUrl"));
        if (url.isEmpty()) throw new BizException("请先上传视频");
        Cremation upd = new Cremation();
        upd.setId(id);
        upd.setVideoUrl(url);
        upd.setUpdateTime(LocalDateTime.now());
        mapper.updateById(upd);
        return Result.ok();
    }

    /** 下一个骨灰编号：B-四位流水 */
    private String nextAshNo() {
        Long n = mapper.selectCount(new QueryWrapper<Cremation>().likeRight("ash_no", "B-"));
        return "B-" + String.format("%04d", (n == null ? 0 : n) + 1);
    }

    /** 集体火化批次号：G-日期-两位流水，不对外作为骨灰编号使用 */
    private String nextGroupNo() {
        String day = LocalDate.now().format(DAY);
        String prefix = "G" + day;
        Long n = mapper.selectCount(new QueryWrapper<Cremation>().likeRight("ash_no", prefix));
        return prefix + String.format("%02d", (n == null ? 0 : n) + 1);
    }

    private Map<String, Object> view(Cremation c) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", c.getId());
        m.put("orderId", c.getOrderId());
        m.put("crematorId", c.getCrematorId());
        m.put("startTime", c.getStartTime());
        m.put("endTime", c.getEndTime());
        m.put("ashNo", c.getAshNo());
        m.put("videoUrl", c.getVideoUrl());
        m.put("furnaceNo", c.getFurnaceNo());
        m.put("remark", c.getRemark());
        m.put("createTime", c.getCreateTime());
        m.put("groupCremation", c.getAshNo() != null && c.getAshNo().startsWith("G"));
        // 时长（分钟），前端列表展示
        if (c.getStartTime() != null && c.getEndTime() != null) {
            m.put("durationMin", java.time.Duration.between(c.getStartTime(), c.getEndTime()).toMinutes());
        }
        ServiceOrder o = c.getOrderId() == null ? null : orderMapper.selectById(c.getOrderId());
        if (o != null) {
            m.put("orderNo", o.getOrderNo());
            m.put("serviceType", o.getServiceType());
            m.put("serviceTypeText", orderService.serviceText(o.getServiceType()));
            m.put("orderStatus", o.getStatus());
            Pet pet = o.getPetId() == null ? null : petMapper.selectById(o.getPetId());
            m.put("petName", pet == null ? "" : pet.getName());
            m.put("petPhoto", pet == null ? "" : pet.getPhoto());
            m.put("petBreed", pet == null ? "" : pet.getBreed());
            SysUser owner = o.getOwnerId() == null ? null : userMapper.selectById(o.getOwnerId());
            m.put("ownerName", owner == null ? "" : owner.getRealName());
        }
        SysUser cremator = c.getCrematorId() == null ? null : userMapper.selectById(c.getCrematorId());
        m.put("crematorName", cremator == null ? "" : cremator.getRealName());
        return m;
    }

    private Long longOf(Object o) {
        if (o == null || String.valueOf(o).isEmpty()) return null;
        return Long.valueOf(String.valueOf(o));
    }

    private LocalDateTime dateTimeOf(Object o) {
        if (o == null) return null;
        String s = String.valueOf(o).trim().replace('T', ' ');
        if (s.isEmpty()) return null;
        if (s.length() == 16) s = s + ":00";
        return LocalDateTime.parse(s, DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"));
    }

    private String str(Object o) { return o == null ? "" : String.valueOf(o).trim(); }
}
