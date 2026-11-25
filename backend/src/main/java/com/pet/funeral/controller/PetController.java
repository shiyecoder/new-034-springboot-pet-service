package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.pet.funeral.common.BizException;
import com.pet.funeral.common.PageResult;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.config.OpLog;
import com.pet.funeral.entity.Pet;
import com.pet.funeral.entity.SysUser;
import com.pet.funeral.mapper.PetMapper;
import com.pet.funeral.mapper.SysUserMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.*;

/**
 * 宠物档案。
 *
 * 宠主只能看自己的宠物；管理员/专员/火化师看全量（他们要按档案核对遗物）。
 * 数据归属校验写在每个读写入口，避免越权（需求文档非功能需求「接口防越权」）。
 */
@RestController
@RequestMapping("/api/pet")
public class PetController {

    @Autowired private PetMapper petMapper;
    @Autowired private SysUserMapper userMapper;

    @GetMapping("/list")
    public Result<PageResult<Map<String, Object>>> list(@RequestParam(defaultValue = "1") long page,
                                                        @RequestParam(defaultValue = "10") long size,
                                                        @RequestParam(required = false) String keyword,
                                                        @RequestParam(required = false) String species) {
        QueryWrapper<Pet> w = new QueryWrapper<>();
        if (UserContext.isOwner()) w.eq("owner_id", UserContext.id());
        if (keyword != null && !keyword.isEmpty()) {
            w.and(q -> q.like("name", keyword).or().like("breed", keyword));
        }
        if (species != null && !species.isEmpty()) w.eq("species", species);
        w.orderByDesc("pass_date").orderByDesc("id");
        Page<Pet> p = petMapper.selectPage(new Page<>(page, Math.min(size, 100)), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Pet pet : p.getRecords()) rows.add(view(pet));
        return Result.ok(PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize()));
    }

    /** 宠主自己的宠物（下拉选择用，不分页） */
    @GetMapping("/mine")
    public Result<List<Map<String, Object>>> mine() {
        QueryWrapper<Pet> w = new QueryWrapper<>();
        if (UserContext.isOwner()) w.eq("owner_id", UserContext.id());
        w.orderByDesc("id");
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Pet pet : petMapper.selectList(w)) rows.add(view(pet));
        return Result.ok(rows);
    }

    @GetMapping("/{id}")
    public Result<Map<String, Object>> detail(@PathVariable Long id) {
        Pet pet = require(id);
        return Result.ok(view(pet));
    }

    @PostMapping
    @OpLog(module = "宠物档案", action = "新增宠物档案")
    public Result<Pet> add(@RequestBody Pet body) {
        if (body.getName() == null || body.getName().trim().isEmpty()) throw new BizException("请填写宠物名");
        if (body.getSpecies() == null || body.getSpecies().isEmpty()) throw new BizException("请选择种类");
        if (body.getPassDate() == null) throw new BizException("请填写离世日期");
        // 宠主只能给自己建档，后台可代客建档
        body.setOwnerId(UserContext.isOwner() ? UserContext.id()
                : (body.getOwnerId() == null ? UserContext.id() : body.getOwnerId()));
        if (body.getPhoto() == null || body.getPhoto().isEmpty()) {
            body.setPhoto("/uploads/seed/pet/01.jpg");
        }
        body.setCreateTime(LocalDateTime.now());
        petMapper.insert(body);
        return Result.ok(body);
    }

    @PutMapping("/{id}")
    @OpLog(module = "宠物档案", action = "修改宠物档案")
    public Result<Void> update(@PathVariable Long id, @RequestBody Pet body) {
        require(id);
        body.setId(id);
        body.setUpdateTime(LocalDateTime.now());
        petMapper.updateById(body);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "宠物档案", action = "删除宠物档案")
    public Result<Void> remove(@PathVariable Long id) {
        require(id);
        petMapper.deleteById(id);
        return Result.ok();
    }

    /** 取档案并校验归属 */
    private Pet require(Long id) {
        Pet pet = petMapper.selectById(id);
        if (pet == null) throw new BizException(404, "宠物档案不存在");
        if (UserContext.isOwner() && !Objects.equals(pet.getOwnerId(), UserContext.id())) {
            throw new BizException(403, "无权查看他人的宠物档案");
        }
        return pet;
    }

    private Map<String, Object> view(Pet pet) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", pet.getId());
        m.put("ownerId", pet.getOwnerId());
        m.put("name", pet.getName());
        m.put("species", pet.getSpecies());
        m.put("breed", pet.getBreed());
        m.put("birthDate", pet.getBirthDate());
        m.put("passDate", pet.getPassDate());
        m.put("weight", pet.getWeight());
        m.put("photo", pet.getPhoto());
        m.put("remark", pet.getRemark());
        m.put("createTime", pet.getCreateTime());
        SysUser owner = pet.getOwnerId() == null ? null : userMapper.selectById(pet.getOwnerId());
        m.put("ownerName", owner == null ? "" : owner.getRealName());
        m.put("ownerPhone", owner == null ? "" : owner.getPhone());
        return m;
    }
}
