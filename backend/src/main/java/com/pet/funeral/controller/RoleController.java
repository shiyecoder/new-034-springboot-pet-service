package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.pet.funeral.common.BizException;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.config.OpLog;
import com.pet.funeral.entity.SysMenu;
import com.pet.funeral.entity.SysRole;
import com.pet.funeral.entity.SysRoleMenu;
import com.pet.funeral.entity.SysUser;
import com.pet.funeral.mapper.SysMenuMapper;
import com.pet.funeral.mapper.SysRoleMapper;
import com.pet.funeral.mapper.SysRoleMenuMapper;
import com.pet.funeral.mapper.SysUserMapper;
import com.pet.funeral.service.AuthService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.*;

/**
 * 角色管理 + 为角色分配菜单。
 *
 * 「分配菜单」只允许在角色维度操作，菜单管理入口本身在 sys_menu.visible=0，
 * 不给任何角色勾选，避免业务角色误改系统菜单结构（需求文档硬性要求 12）。
 */
@RestController
@RequestMapping("/api/role")
public class RoleController {

    @Autowired private SysRoleMapper roleMapper;
    @Autowired private SysRoleMenuMapper roleMenuMapper;
    @Autowired private SysMenuMapper menuMapper;
    @Autowired private SysUserMapper userMapper;
    @Autowired private AuthService authService;

    @GetMapping("/list")
    public Result<List<Map<String, Object>>> list() {
        UserContext.requireRole("admin");
        List<SysRole> roles = roleMapper.selectList(new QueryWrapper<SysRole>().orderByAsc("id"));
        List<Map<String, Object>> rows = new ArrayList<>();
        for (SysRole r : roles) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("id", r.getId());
            m.put("code", r.getCode());
            m.put("name", r.getName());
            m.put("permissions", r.getPermissions());
            m.put("remark", r.getRemark());
            m.put("createTime", r.getCreateTime());
            m.put("userCount", userMapper.selectCount(new QueryWrapper<SysUser>().eq("role_code", r.getCode())));
            m.put("menuCount", roleMenuMapper.selectCount(new QueryWrapper<SysRoleMenu>().eq("role_id", r.getId())));
            rows.add(m);
        }
        return Result.ok(rows);
    }

    @PostMapping
    @OpLog(module = "角色管理", action = "新增角色")
    public Result<SysRole> add(@RequestBody SysRole body) {
        UserContext.requireRole("admin");
        if (body.getCode() == null || body.getCode().trim().isEmpty()) throw new BizException("请填写角色编码");
        if (roleMapper.selectCount(new QueryWrapper<SysRole>().eq("code", body.getCode())) > 0) {
            throw new BizException("角色编码已存在");
        }
        if (body.getPermissions() == null) body.setPermissions("[]");
        body.setCreateTime(LocalDateTime.now());
        roleMapper.insert(body);
        return Result.ok(body);
    }

    @PutMapping("/{id}")
    @OpLog(module = "角色管理", action = "修改角色")
    public Result<Void> update(@PathVariable Long id, @RequestBody SysRole body) {
        UserContext.requireRole("admin");
        body.setId(id);
        roleMapper.updateById(body);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "角色管理", action = "删除角色")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("admin");
        SysRole r = roleMapper.selectById(id);
        if (r == null) throw new BizException(404, "角色不存在");
        if (userMapper.selectCount(new QueryWrapper<SysUser>().eq("role_code", r.getCode())) > 0) {
            throw new BizException("该角色下还有账号，无法删除");
        }
        roleMenuMapper.delete(new QueryWrapper<SysRoleMenu>().eq("role_id", id));
        roleMapper.deleteById(id);
        return Result.ok();
    }

    /** 某角色已分配的菜单 ID 列表 */
    @GetMapping("/{id}/menus")
    public Result<List<Long>> menus(@PathVariable Long id) {
        UserContext.requireRole("admin");
        List<SysRoleMenu> rels = roleMenuMapper.selectList(new QueryWrapper<SysRoleMenu>().eq("role_id", id));
        List<Long> ids = new ArrayList<>();
        for (SysRoleMenu r : rels) ids.add(r.getMenuId());
        return Result.ok(ids);
    }

    /** 为角色分配菜单（全量覆盖） */
    @PutMapping("/{id}/menus")
    @Transactional
    @OpLog(module = "角色管理", action = "分配菜单")
    public Result<Void> assign(@PathVariable Long id, @RequestBody Map<String, List<Long>> body) {
        UserContext.requireRole("admin");
        SysRole role = roleMapper.selectById(id);
        if (role == null) throw new BizException(404, "角色不存在");
        if ("admin".equals(role.getCode())) throw new BizException("管理员权限固定，不允许调整");
        List<Long> menuIds = body.getOrDefault("menuIds", Collections.emptyList());
        roleMenuMapper.delete(new QueryWrapper<SysRoleMenu>().eq("role_id", id));
        for (Long mid : menuIds) {
            // 菜单管理入口（visible=0）不可分配
            SysMenu m = menuMapper.selectById(mid);
            if (m == null || (m.getVisible() != null && m.getVisible() == 0)) continue;
            SysRoleMenu rel = new SysRoleMenu();
            rel.setRoleId(id);
            rel.setMenuId(mid);
            roleMenuMapper.insert(rel);
        }
        return Result.ok();
    }

    /** 菜单树（分配菜单弹窗用，排除隐藏菜单） */
    @GetMapping("/menu-tree")
    public Result<List<Map<String, Object>>> menuTree() {
        UserContext.requireRole("admin");
        List<SysMenu> all = menuMapper.selectList(new QueryWrapper<SysMenu>()
                .eq("visible", 1).orderByAsc("sort"));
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
}
