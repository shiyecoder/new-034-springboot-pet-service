package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.pet.funeral.common.BizException;
import com.pet.funeral.common.PageResult;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.config.OpLog;
import com.pet.funeral.entity.GoodsOrder;
import com.pet.funeral.entity.MemorialGoods;
import com.pet.funeral.entity.Pet;
import com.pet.funeral.mapper.GoodsOrderMapper;
import com.pet.funeral.mapper.MemorialGoodsMapper;
import com.pet.funeral.mapper.PetMapper;
import com.pet.funeral.mapper.SysUserMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;

/**
 * 纪念品：目录（管理员维护）+ 定制订单（宠主下单，管理员推进状态）。
 * 状态：0 待确认 → 1 制作中 → 2 已发货 → 3 已完成
 */
@RestController
@RequestMapping("/api/goods")
public class GoodsController {

    @Autowired private MemorialGoodsMapper goodsMapper;
    @Autowired private GoodsOrderMapper orderMapper;
    @Autowired private PetMapper petMapper;
    @Autowired private SysUserMapper userMapper;

    @GetMapping("/list")
    public Result<List<MemorialGoods>> list(@RequestParam(required = false) String category,
                                            @RequestParam(required = false) Integer status) {
        QueryWrapper<MemorialGoods> w = new QueryWrapper<>();
        if (!UserContext.isAdmin()) w.eq("status", 1);
        else if (status != null) w.eq("status", status);
        if (category != null && !category.isEmpty()) w.eq("category", category);
        w.orderByAsc("category").orderByDesc("sales");
        return Result.ok(goodsMapper.selectList(w));
    }

    @PostMapping
    @OpLog(module = "纪念品", action = "新增纪念品")
    public Result<MemorialGoods> add(@RequestBody MemorialGoods body) {
        UserContext.requireRole("admin");
        if (body.getName() == null || body.getName().trim().isEmpty()) throw new BizException("请填写纪念品名称");
        if (body.getPrice() == null) throw new BizException("请填写价格");
        if (body.getStatus() == null) body.setStatus(1);
        if (body.getStock() == null) body.setStock(0);
        if (body.getSales() == null) body.setSales(0);
        if (body.getCover() == null || body.getCover().isEmpty()) body.setCover("/uploads/seed/goods/01.jpg");
        body.setCreateTime(LocalDateTime.now());
        goodsMapper.insert(body);
        return Result.ok(body);
    }

    @PutMapping("/{id}")
    @OpLog(module = "纪念品", action = "修改纪念品")
    public Result<Void> update(@PathVariable Long id, @RequestBody MemorialGoods body) {
        UserContext.requireRole("admin");
        body.setId(id);
        body.setUpdateTime(LocalDateTime.now());
        goodsMapper.updateById(body);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "纪念品", action = "删除纪念品")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("admin");
        goodsMapper.deleteById(id);
        return Result.ok();
    }

    /** 宠主下单定制 */
    @PostMapping("/order")
    @Transactional
    @OpLog(module = "纪念品", action = "定制下单")
    public Result<Map<String, Object>> createOrder(@RequestBody Map<String, Object> body) {
        Long goodsId = longOf(body.get("goodsId"));
        if (goodsId == null) throw new BizException("请选择纪念品");
        MemorialGoods g = goodsMapper.selectById(goodsId);
        if (g == null) throw new BizException(404, "纪念品不存在");
        if (g.getStatus() != null && g.getStatus() == 0) throw new BizException("该纪念品已下架");
        Integer qty = intOf(body.get("quantity"));
        if (qty == null || qty < 1) qty = 1;
        if (g.getStock() != null && g.getStock() < qty) throw new BizException("库存不足，当前仅剩 " + g.getStock() + " 件");

        Long petId = longOf(body.get("petId"));
        if (petId != null) {
            Pet pet = petMapper.selectById(petId);
            if (pet == null) throw new BizException(404, "关联的宠物档案不存在");
            if (UserContext.isOwner() && !Objects.equals(pet.getOwnerId(), UserContext.id())) {
                throw new BizException(403, "只能为自己的宠物定制");
            }
        }

        GoodsOrder o = new GoodsOrder();
        o.setOrderNo("GO" + LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMddHHmmss")));
        o.setGoodsId(goodsId);
        o.setOwnerId(UserContext.id());
        o.setPetId(petId);
        o.setQuantity(qty);
        o.setAmount(g.getPrice().multiply(new BigDecimal(qty)));
        o.setStatus(0);
        o.setRemark(str(body.get("remark")));
        o.setCreateTime(LocalDateTime.now());
        orderMapper.insert(o);

        // 扣库存、加销量
        MemorialGoods upd = new MemorialGoods();
        upd.setId(goodsId);
        upd.setStock((g.getStock() == null ? 0 : g.getStock()) - qty);
        upd.setSales((g.getSales() == null ? 0 : g.getSales()) + qty);
        goodsMapper.updateById(upd);

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("id", o.getId());
        data.put("orderNo", o.getOrderNo());
        data.put("amount", o.getAmount());
        return Result.ok(data);
    }

    @GetMapping("/order/list")
    public Result<PageResult<Map<String, Object>>> orderList(@RequestParam(defaultValue = "1") long page,
                                                             @RequestParam(defaultValue = "10") long size,
                                                             @RequestParam(required = false) Integer status) {
        QueryWrapper<GoodsOrder> w = new QueryWrapper<>();
        if (UserContext.isOwner()) w.eq("owner_id", UserContext.id());
        if (status != null) w.eq("status", status);
        w.orderByDesc("create_time");
        Page<GoodsOrder> p = orderMapper.selectPage(new Page<>(page, Math.min(size, 100)), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (GoodsOrder o : p.getRecords()) rows.add(orderView(o));
        return Result.ok(PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize()));
    }

    @PutMapping("/order/{id}/status")
    @OpLog(module = "纪念品", action = "更新定制状态")
    public Result<Void> updateStatus(@PathVariable Long id, @RequestBody Map<String, Object> body) {
        UserContext.requireRole("admin");
        GoodsOrder o = orderMapper.selectById(id);
        if (o == null) throw new BizException(404, "定制订单不存在");
        Integer status = intOf(body.get("status"));
        if (status == null || status < 0 || status > 3) throw new BizException("状态值不合法");
        if (status < o.getStatus()) throw new BizException("不能回退到之前的状态");
        GoodsOrder upd = new GoodsOrder();
        upd.setId(id);
        upd.setStatus(status);
        upd.setUpdateTime(LocalDateTime.now());
        orderMapper.updateById(upd);
        return Result.ok();
    }

    private Map<String, Object> orderView(GoodsOrder o) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", o.getId());
        m.put("orderNo", o.getOrderNo());
        m.put("goodsId", o.getGoodsId());
        m.put("ownerId", o.getOwnerId());
        m.put("petId", o.getPetId());
        m.put("quantity", o.getQuantity());
        m.put("amount", o.getAmount());
        m.put("status", o.getStatus());
        m.put("remark", o.getRemark());
        m.put("createTime", o.getCreateTime());
        MemorialGoods g = o.getGoodsId() == null ? null : goodsMapper.selectById(o.getGoodsId());
        m.put("goodsName", g == null ? "" : g.getName());
        m.put("goodsCover", g == null ? "" : g.getCover());
        m.put("category", g == null ? "" : g.getCategory());
        var owner = o.getOwnerId() == null ? null : userMapper.selectById(o.getOwnerId());
        m.put("ownerName", owner == null ? "" : owner.getRealName());
        m.put("ownerPhone", owner == null ? "" : owner.getPhone());
        Pet pet = o.getPetId() == null ? null : petMapper.selectById(o.getPetId());
        m.put("petName", pet == null ? "" : pet.getName());
        return m;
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
