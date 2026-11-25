package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.pet.funeral.common.BizException;
import com.pet.funeral.common.PageResult;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.config.OpLog;
import com.pet.funeral.entity.SysRole;
import com.pet.funeral.entity.SysUser;
import com.pet.funeral.mapper.SysRoleMapper;
import com.pet.funeral.mapper.SysUserMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.*;
import java.util.stream.Collectors;

/** 账号管理（管理员）与岗位人员查询（派单、火化登记用） */
@RestController
@RequestMapping("/api/user")
public class UserController {

    @Autowired private SysUserMapper userMapper;
    @Autowired private SysRoleMapper roleMapper;
    @Autowired private PasswordEncoder passwordEncoder;

    @GetMapping("/list")
    public Result<PageResult<Map<String, Object>>> list(@RequestParam(defaultValue = "1") long page,
                                                        @RequestParam(defaultValue = "10") long size,
                                                        @RequestParam(required = false) String keyword,
                                                        @RequestParam(required = false) String roleCode,
                                                        @RequestParam(required = false) Integer status) {
        UserContext.requireRole("admin");
        QueryWrapper<SysUser> w = new QueryWrapper<>();
        if (keyword != null && !keyword.isEmpty()) {
            w.and(q -> q.like("username", keyword).or().like("real_name", keyword).or().like("phone", keyword));
        }
        if (roleCode != null && !roleCode.isEmpty()) w.eq("role_code", roleCode);
        if (status != null) w.eq("status", status);
        w.orderByDesc("create_time");
        Page<SysUser> p = userMapper.selectPage(new Page<>(page, Math.min(size, 100)), w);
        List<Map<String, Object>> rows = p.getRecords().stream().map(this::brief).collect(Collectors.toList());
        return Result.ok(PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize()));
    }

    /** 按角色取在职人员（派单下拉、火化师下拉） */
    @GetMapping("/by-role/{roleCode}")
    public Result<List<Map<String, Object>>> byRole(@PathVariable String roleCode) {
        List<SysUser> list = userMapper.selectList(new QueryWrapper<SysUser>()
                .eq("role_code", roleCode).eq("status", 1).orderByAsc("id"));
        List<Map<String, Object>> rows = new ArrayList<>();
        for (SysUser u : list) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("id", u.getId());
            m.put("realName", u.getRealName());
            m.put("phone", u.getPhone());
            m.put("orgName", u.getOrgName());
            rows.add(m);
        }
        return Result.ok(rows);
    }

    @PostMapping
    @OpLog(module = "账号管理", action = "新增账号")
    public Result<SysUser> add(@RequestBody Map<String, Object> body) {
        UserContext.requireRole("admin");
        String username = str(body.get("username"));
        if (username.length() < 4) throw new BizException("账号至少 4 位");
        if (userMapper.selectCount(new QueryWrapper<SysUser>().eq("username", username)) > 0) {
            throw new BizException("该账号已存在");
        }
        String phone = str(body.get("phone"));
        if (phone.length() != 11) throw new BizException("请填写 11 位手机号");
        if (userMapper.selectCount(new QueryWrapper<SysUser>().eq("phone", phone)) > 0) {
            throw new BizException("该手机号已被使用");
        }
        SysUser u = new SysUser();
        u.setUsername(username);
        u.setPassword(passwordEncoder.encode(str(body.getOrDefault("password", "123456"))));
        u.setRealName(str(body.get("realName")));
        u.setPhone(phone);
        u.setRoleCode(str(body.getOrDefault("roleCode", "staff")));
        u.setAvatar(str(body.getOrDefault("avatar", "/uploads/seed/avatar/01.jpg")));
        u.setStatus(1);
        u.setOrgName(str(body.get("orgName")));
        u.setTitle(titleOf(u.getRoleCode()));
        u.setCreateTime(LocalDateTime.now());
        userMapper.insert(u);
        return Result.ok(u);
    }

    @PutMapping("/{id}")
    @OpLog(module = "账号管理", action = "修改账号")
    public Result<Void> update(@PathVariable Long id, @RequestBody Map<String, Object> body) {
        UserContext.requireRole("admin");
        SysUser old = userMapper.selectById(id);
        if (old == null) throw new BizException(404, "账号不存在");
        SysUser u = new SysUser();
        u.setId(id);
        if (body.get("realName") != null) u.setRealName(str(body.get("realName")));
        if (body.get("phone") != null) u.setPhone(str(body.get("phone")));
        if (body.get("avatar") != null) u.setAvatar(str(body.get("avatar")));
        if (body.get("orgName") != null) u.setOrgName(str(body.get("orgName")));
        if (body.get("status") != null) u.setStatus(Integer.valueOf(str(body.get("status"))));
        if (body.get("roleCode") != null) {
            u.setRoleCode(str(body.get("roleCode")));
            u.setTitle(titleOf(u.getRoleCode()));
        }
        userMapper.updateById(u);
        return Result.ok();
    }

    /** 重置密码为 123456（管理员操作） */
    @PutMapping("/{id}/reset-password")
    @OpLog(module = "账号管理", action = "重置密码")
    public Result<Void> reset(@PathVariable Long id) {
        UserContext.requireRole("admin");
        SysUser u = new SysUser();
        u.setId(id);
        u.setPassword(passwordEncoder.encode("123456"));
        userMapper.updateById(u);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "账号管理", action = "删除账号")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("admin");
        if (Objects.equals(id, UserContext.id())) throw new BizException("不能删除当前登录账号");
        userMapper.deleteById(id);
        return Result.ok();
    }

    private Map<String, Object> brief(SysUser u) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", u.getId());
        m.put("username", u.getUsername());
        m.put("realName", u.getRealName());
        m.put("phone", u.getPhone());
        m.put("avatar", u.getAvatar());
        m.put("roleCode", u.getRoleCode());
        m.put("title", u.getTitle());
        m.put("orgName", u.getOrgName());
        m.put("status", u.getStatus());
        m.put("lastLoginAt", u.getLastLoginAt());
        m.put("createTime", u.getCreateTime());
        return m;
    }

    private String titleOf(String role) {
        if (role == null) return "服务专员";
        switch (role) {
            case "admin": return "管理员";
            case "staff": return "服务专员";
            case "cremator": return "火化师";
            case "owner": return "宠主";
            default: return "服务专员";
        }
    }

    private String str(Object o) { return o == null ? "" : String.valueOf(o).trim(); }
}
