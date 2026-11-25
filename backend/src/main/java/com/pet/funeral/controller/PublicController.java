package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.pet.funeral.common.BizException;
import com.pet.funeral.common.Result;
import com.pet.funeral.entity.*;
import com.pet.funeral.mapper.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.time.temporal.ChronoUnit;
import java.util.*;

/**
 * 公开接口（无需登录）：门户首屏、服务价目、纪念墙、公开纪念页。
 *
 * 只暴露展示必需字段：不返回手机号、地址等隐私数据。
 */
@RestController
@RequestMapping("/api/public")
public class PublicController {

    @Autowired private ServiceItemMapper itemMapper;
    @Autowired private MemorialGoodsMapper goodsMapper;
    @Autowired private MemorialMapper memorialMapper;
    @Autowired private PetMapper petMapper;
    @Autowired private SysNoticeMapper noticeMapper;

    /** 门户首屏：上架服务 + 纪念墙 + 公告 + 平台数字 */
    @GetMapping("/home")
    public Result<Map<String, Object>> home() {
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("services", itemMapper.selectList(new QueryWrapper<ServiceItem>()
                .eq("status", 1).orderByAsc("service_type").orderByAsc("price")));
        data.put("goods", goodsMapper.selectList(new QueryWrapper<MemorialGoods>()
                .eq("status", 1).orderByDesc("sales").last("limit 6")));
        data.put("notices", noticeMapper.selectList(new QueryWrapper<SysNotice>()
                .eq("publish_status", 1).orderByDesc("publish_at").last("limit 4")));
        List<Memorial> wall = memorialMapper.selectList(new QueryWrapper<Memorial>()
                .eq("visibility", 1).orderByDesc("view_count").last("limit 6"));
        List<Map<String, Object>> cards = new ArrayList<>();
        for (Memorial m : wall) cards.add(card(m));
        data.put("memorials", cards);
        Map<String, Object> stat = new LinkedHashMap<>();
        stat.put("families", memorialMapper.selectCount(new QueryWrapper<Memorial>()));
        stat.put("views", memorialMapper.selectList(new QueryWrapper<Memorial>())
                .stream().mapToLong(m -> m.getViewCount() == null ? 0 : m.getViewCount()).sum());
        data.put("stat", stat);
        return Result.ok(data);
    }

    /** 公开纪念页：只返回 visibility=1 的 */
    @GetMapping("/memorial/{petId}")
    public Result<Map<String, Object>> memorial(@PathVariable Long petId) {
        Memorial m = memorialMapper.selectOne(new QueryWrapper<Memorial>()
                .eq("pet_id", petId).last("limit 1"));
        if (m == null) throw new BizException(404, "纪念页不存在");
        if (m.getVisibility() == null || m.getVisibility() == 0) throw new BizException(403, "该纪念页已设为私密");

        Map<String, Object> v = new LinkedHashMap<>();
        v.put("id", m.getId());
        v.put("title", m.getTitle());
        v.put("message", m.getMessage());
        v.put("viewCount", (m.getViewCount() == null ? 0 : m.getViewCount()) + 1);
        v.put("createTime", m.getCreateTime());
        List<String> photos = new ArrayList<>();
        if (m.getPhotos() != null) {
            for (String s : m.getPhotos().split(",")) if (!s.trim().isEmpty()) photos.add(s.trim());
        }
        v.put("photos", photos);
        Pet pet = petMapper.selectById(petId);
        if (pet != null) {
            v.put("petName", pet.getName());
            v.put("species", pet.getSpecies());
            v.put("breed", pet.getBreed());
            v.put("birthDate", pet.getBirthDate());
            v.put("passDate", pet.getPassDate());
            if (pet.getBirthDate() != null && pet.getPassDate() != null) {
                long months = ChronoUnit.MONTHS.between(pet.getBirthDate(), pet.getPassDate());
                v.put("companionText", (months / 12) + " 年 " + (months % 12) + " 个月");
            }
        }
        return Result.ok(v);
    }

    /** 公开价目表 */
    @GetMapping("/services")
    public Result<List<ServiceItem>> services() {
        return Result.ok(itemMapper.selectList(new QueryWrapper<ServiceItem>()
                .eq("status", 1).orderByAsc("service_type").orderByAsc("price")));
    }

    /** 公开纪念品目录 */
    @GetMapping("/goods")
    public Result<List<MemorialGoods>> goods() {
        return Result.ok(goodsMapper.selectList(new QueryWrapper<MemorialGoods>()
                .eq("status", 1).orderByDesc("sales")));
    }

    private Map<String, Object> card(Memorial m) {
        Map<String, Object> c = new LinkedHashMap<>();
        c.put("petId", m.getPetId());
        c.put("title", m.getTitle());
        c.put("message", m.getMessage());
        c.put("cover", m.getPhotos() == null || m.getPhotos().isEmpty() ? "" : m.getPhotos().split(",")[0]);
        c.put("viewCount", m.getViewCount());
        Pet pet = m.getPetId() == null ? null : petMapper.selectById(m.getPetId());
        if (pet != null) {
            c.put("petName", pet.getName());
            c.put("breed", pet.getBreed());
            c.put("birthDate", pet.getBirthDate());
            c.put("passDate", pet.getPassDate());
        }
        return c;
    }
}
