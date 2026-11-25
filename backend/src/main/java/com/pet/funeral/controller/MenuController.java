package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.pet.funeral.common.BizException;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.config.OpLog;
import com.pet.funeral.entity.SysMenu;
import com.pet.funeral.entity.SysRoleMenu;
import com.pet.funeral.mapper.SysMenuMapper;
import com.pet.funeral.mapper.SysRoleMenuMapper;
import com.pet.funeral.service.AuthService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.*;

/**
 * 菜单管理 + 当前角色可见菜单。
 *
 * 注意：菜单管理本身（/system/menus）在 sys_menu 里 visible=0，
 * 既不出现在侧边栏，也不能被分配到其它角色，只有管理员直接访问路由才能看到。
 */
@RestController
@RequestMapping("/api/menu")
public class MenuController {

    @Autowired private SysMenuMapper menuMapper;
    @Autowired private SysRoleMenuMapper roleMenuMapper;
    @Autowired private AuthService authService;

    /** 当前登录人可见菜单（前端侧边栏据此渲染） */
    @GetMapping("/routes")
    public Result<List<Map<String, Object>>> routes() {
        return Result.ok(authService.menus(UserContext.role()));
    }

    /** 全量菜单树（菜单管理页，含隐藏项） */
    @GetMapping("/tree")
    public Result<List<Map<String, Object>>> tree() {
        UserContext.requireRole("admin");
        List<SysMenu> all = menuMapper.selectList(new QueryWrapper<SysMenu>()
                .orderByAsc("sort").orderByAsc("id"));
        Map<Long, Map<String, Object>> nodeMap = new LinkedHashMap<>();
        for (SysMenu m : all) nodeMap.put(m.getId(), authService.node(m));
        List<Map<String, Object>> roots = new ArrayList<>();
        for (SysMenu m : all) {
            Map<String, Object> n = nodeMap.get(m.getId());
            if (m.getParentId() == null || m.getParentId() == 0) roots.add(n);
            else {
                Map<String, Object> p = nodeMap.get(m.getParentId());
                if (p == null) roots.add(n);
                else {
                    @SuppressWarnings("unchecked")
                    List<Map<String, Object>> kids = (List<Map<String, Object>>) p.get("children");
                    kids.add(n);
                }
            }
        }
        return Result.ok(roots);
    }

    @PostMapping
    @OpLog(module = "菜单管理", action = "新增菜单")
    public Result<SysMenu> add(@RequestBody SysMenu body) {
        UserContext.requireRole("admin");
        if (body.getName() == null || body.getName().trim().isEmpty()) throw new BizException("请填写菜单名称");
        if (body.getParentId() == null) body.setParentId(0L);
        if (body.getSort() == null) body.setSort(99);
        if (body.getVisible() == null) body.setVisible(1);
        body.setCreateTime(LocalDateTime.now());
        menuMapper.insert(body);
        return Result.ok(body);
    }

    @PutMapping("/{id}")
    @OpLog(module = "菜单管理", action = "修改菜单")
    public Result<Void> update(@PathVariable Long id, @RequestBody SysMenu body) {
        UserContext.requireRole("admin");
        body.setId(id);
        menuMapper.updateById(body);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "菜单管理", action = "删除菜单")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("admin");
        if (menuMapper.selectCount(new QueryWrapper<SysMenu>().eq("parent_id", id)) > 0) {
            throw new BizException("请先删除子菜单");
        }
        roleMenuMapper.delete(new QueryWrapper<SysRoleMenu>().eq("menu_id", id));
        menuMapper.deleteById(id);
        return Result.ok();
    }
}
