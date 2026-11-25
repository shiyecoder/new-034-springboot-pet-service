package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.pet.funeral.common.BizException;
import com.pet.funeral.common.PageResult;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.config.OpLog;
import com.pet.funeral.entity.Memorial;
import com.pet.funeral.entity.Pet;
import com.pet.funeral.entity.ServiceOrder;
import com.pet.funeral.mapper.MemorialMapper;
import com.pet.funeral.mapper.PetMapper;
import com.pet.funeral.mapper.ServiceOrderMapper;
import com.pet.funeral.mapper.SysUserMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.*;

/**
 * 纪念页。
 *
 * 规则（需求文档 3.4 第 4 条）：默认公开可访问，宠主可设为私密。
 * 照片字段在库里是逗号分隔的路径串，接口层统一转成数组，前端直接用。
 */
@RestController
@RequestMapping("/api/memorial")
public class MemorialController {

    @Autowired private MemorialMapper mapper;
    @Autowired private PetMapper petMapper;
    @Autowired private SysUserMapper userMapper;
    @Autowired private ServiceOrderMapper orderMapper;

    @GetMapping("/list")
    public Result<PageResult<Map<String, Object>>> list(@RequestParam(defaultValue = "1") long page,
                                                        @RequestParam(defaultValue = "10") long size,
                                                        @RequestParam(required = false) String keyword,
                                                        @RequestParam(required = false) Integer visibility) {
        QueryWrapper<Memorial> w = new QueryWrapper<>();
        // 宠主只看自己的；后台看全部
        if (UserContext.isOwner()) w.eq("owner_id", UserContext.id());
        if (visibility != null) w.eq("visibility", visibility);
        if (keyword != null && !keyword.isEmpty()) w.like("title", keyword);
        w.orderByDesc("create_time");
        Page<Memorial> p = mapper.selectPage(new Page<>(page, Math.min(size, 100)), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Memorial m : p.getRecords()) rows.add(view(m, false));
        return Result.ok(PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize()));
    }

    /** 按宠物查看纪念页（公开访问也走这里，前提是 visibility=1） */
    @GetMapping("/by-pet/{petId}")
    public Result<Map<String, Object>> byPet(@PathVariable Long petId) {
        Memorial m = mapper.selectOne(new QueryWrapper<Memorial>().eq("pet_id", petId).last("limit 1"));
        if (m == null) throw new BizException(404, "该宠物还没有纪念页");
        boolean owner = UserContext.isOwner() && Objects.equals(m.getOwnerId(), UserContext.id());
        if (!owner && !UserContext.isBackOffice() && (m.getVisibility() == null || m.getVisibility() == 0)) {
            throw new BizException(403, "该纪念页已设为私密");
        }
        if (m.getVisibility() != null && m.getVisibility() == 1) {
            // 公开页访问量 +1（简单计数，不做防刷）
            Memorial upd = new Memorial();
            upd.setId(m.getId());
            upd.setViewCount((m.getViewCount() == null ? 0 : m.getViewCount()) + 1);
            mapper.updateById(upd);
            m.setViewCount((m.getViewCount() == null ? 0 : m.getViewCount()) + 1);
        }
        return Result.ok(view(m, true));
    }

    @GetMapping("/{id}")
    public Result<Map<String, Object>> detail(@PathVariable Long id) {
        Memorial m = mapper.selectById(id);
        if (m == null) throw new BizException(404, "纪念页不存在");
        if (UserContext.isOwner() && !Objects.equals(m.getOwnerId(), UserContext.id())) {
            throw new BizException(403, "无权查看他人纪念页");
        }
        return Result.ok(view(m, true));
    }

    @PostMapping
    @OpLog(module = "纪念页", action = "创建纪念页")
    public Result<Map<String, Object>> add(@RequestBody Map<String, Object> body) {
        Long petId = longOf(body.get("petId"));
        if (petId == null) throw new BizException("请选择宠物");
        Pet pet = petMapper.selectById(petId);
        if (pet == null) throw new BizException(404, "宠物档案不存在");
        if (UserContext.isOwner() && !Objects.equals(pet.getOwnerId(), UserContext.id())) {
            throw new BizException(403, "只能为自己的宠物创建纪念页");
        }
        if (mapper.selectCount(new QueryWrapper<Memorial>().eq("pet_id", petId)) > 0) {
            throw new BizException("该宠物已有纪念页，可直接编辑");
        }
        Memorial m = new Memorial();
        m.setPetId(petId);
        m.setOwnerId(pet.getOwnerId());
        m.setTitle(str(body.getOrDefault("title", pet.getName() + " 的纪念页")));
        m.setPhotos(joinPhotos(body.get("photos"), pet.getPhoto()));
        m.setMessage(str(body.get("message")));
        m.setAnniversaryRemind(body.get("anniversaryRemind") == null ? 1 : intOf(body.get("anniversaryRemind")));
        m.setVisibility(body.get("visibility") == null ? 1 : intOf(body.get("visibility")));
        m.setViewCount(0);
        m.setCreateTime(LocalDateTime.now());
        mapper.insert(m);
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("id", m.getId());
        data.put("title", m.getTitle());
        return Result.ok(data);
    }

    @PutMapping("/{id}")
    @OpLog(module = "纪念页", action = "编辑纪念页")
    public Result<Void> update(@PathVariable Long id, @RequestBody Map<String, Object> body) {
        Memorial m = mapper.selectById(id);
        if (m == null) throw new BizException(404, "纪念页不存在");
        if (UserContext.isOwner() && !Objects.equals(m.getOwnerId(), UserContext.id())) {
            throw new BizException(403, "无权修改他人纪念页");
        }
        Memorial upd = new Memorial();
        upd.setId(id);
        if (body.get("title") != null) upd.setTitle(str(body.get("title")));
        if (body.get("message") != null) upd.setMessage(str(body.get("message")));
        if (body.get("photos") != null) upd.setPhotos(joinPhotos(body.get("photos"), null));
        if (body.get("anniversaryRemind") != null) upd.setAnniversaryRemind(intOf(body.get("anniversaryRemind")));
        if (body.get("visibility") != null) upd.setVisibility(intOf(body.get("visibility")));
        upd.setUpdateTime(LocalDateTime.now());
        mapper.updateById(upd);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "纪念页", action = "删除纪念页")
    public Result<Void> remove(@PathVariable Long id) {
        Memorial m = mapper.selectById(id);
        if (m == null) throw new BizException(404, "纪念页不存在");
        if (UserContext.isOwner() && !Objects.equals(m.getOwnerId(), UserContext.id())) {
            throw new BizException(403, "无权删除他人纪念页");
        }
        mapper.deleteById(id);
        return Result.ok();
    }

    /** 公开纪念墙：所有人可看，只返回 visibility=1 的 */
    @GetMapping("/wall")
    public Result<List<Map<String, Object>>> wall(@RequestParam(defaultValue = "6") int limit) {
        List<Memorial> list = mapper.selectList(new QueryWrapper<Memorial>()
                .eq("visibility", 1).orderByDesc("view_count").last("limit " + Math.min(limit, 24)));
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Memorial m : list) rows.add(view(m, false));
        return Result.ok(rows);
    }

    private String joinPhotos(Object photos, String fallback) {
        if (photos instanceof List) {
            List<?> arr = (List<?>) photos;
            List<String> list = new ArrayList<>();
            for (Object o : arr) {
                String s = str(o);
                if (!s.isEmpty()) list.add(s);
            }
            if (!list.isEmpty()) return String.join(",", list);
        } else if (photos != null && !str(photos).isEmpty()) {
            return str(photos);
        }
        return fallback == null ? "" : fallback;
    }

    private Map<String, Object> view(Memorial m, boolean detail) {
        Map<String, Object> v = new LinkedHashMap<>();
        v.put("id", m.getId());
        v.put("petId", m.getPetId());
        v.put("ownerId", m.getOwnerId());
        v.put("title", m.getTitle());
        v.put("message", m.getMessage());
        v.put("anniversaryRemind", m.getAnniversaryRemind());
        v.put("visibility", m.getVisibility());
        v.put("viewCount", m.getViewCount());
        v.put("createTime", m.getCreateTime());
        List<String> photos = new ArrayList<>();
        if (m.getPhotos() != null && !m.getPhotos().isEmpty()) {
            for (String s : m.getPhotos().split(",")) if (!s.trim().isEmpty()) photos.add(s.trim());
        }
        v.put("photos", photos);
        v.put("cover", photos.isEmpty() ? "" : photos.get(0));

        Pet pet = m.getPetId() == null ? null : petMapper.selectById(m.getPetId());
        if (pet != null) {
            v.put("petName", pet.getName());
            v.put("species", pet.getSpecies());
            v.put("breed", pet.getBreed());
            v.put("birthDate", pet.getBirthDate());
            v.put("passDate", pet.getPassDate());
            v.put("petPhoto", pet.getPhoto());
            // 陪伴时长：按生日到离世日的自然月
            if (pet.getBirthDate() != null && pet.getPassDate() != null) {
                long months = java.time.temporal.ChronoUnit.MONTHS.between(pet.getBirthDate(), pet.getPassDate());
                v.put("companionText", (months / 12) + " 年 " + (months % 12) + " 个月");
            }
        }
        if (UserContext.isBackOffice() || (UserContext.isOwner() && Objects.equals(m.getOwnerId(), UserContext.id()))) {
            var owner = m.getOwnerId() == null ? null : userMapper.selectById(m.getOwnerId());
            v.put("ownerName", owner == null ? "" : owner.getRealName());
            v.put("ownerPhone", owner == null ? "" : owner.getPhone());
        }
        if (detail) {
            // 时间轴：取该宠物最近的订单节点，用于纪念页「最后的日子」
            List<ServiceOrder> orders = orderMapper.selectList(new QueryWrapper<ServiceOrder>()
                    .eq("pet_id", m.getPetId()).orderByDesc("create_time").last("limit 1"));
            if (!orders.isEmpty()) {
                ServiceOrder o = orders.get(0);
                v.put("orderNo", o.getOrderNo());
                v.put("orderStatus", o.getStatus());
                v.put("acceptTime", o.getAcceptTime());
                v.put("pickupTime", o.getPickupTime());
                v.put("finishTime", o.getFinishTime());
            }
        }
        return v;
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
