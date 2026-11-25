package com.pet.funeral.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.pet.funeral.common.BizException;
import com.pet.funeral.common.PageResult;
import com.pet.funeral.common.Result;
import com.pet.funeral.common.UserContext;
import com.pet.funeral.config.OpLog;
import com.pet.funeral.entity.SysNotice;
import com.pet.funeral.mapper.SysNoticeMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.List;

/** 公告管理：管理员维护，前台按角色过滤已发布公告 */
@RestController
@RequestMapping("/api/notice")
public class NoticeController {

    @Autowired private SysNoticeMapper mapper;

    @GetMapping("/list")
    public Result<PageResult<SysNotice>> list(@RequestParam(defaultValue = "1") long page,
                                              @RequestParam(defaultValue = "10") long size,
                                              @RequestParam(required = false) Integer status,
                                              @RequestParam(required = false) String keyword) {
        QueryWrapper<SysNotice> w = new QueryWrapper<>();
        // 非管理员只能看到已发布公告，且只看到面向自己角色或全体的
        if (!UserContext.isAdmin()) {
            w.eq("publish_status", 1);
            w.and(q -> q.isNull("target_role").or().eq("target_role", "").or().eq("target_role", UserContext.role()));
        } else if (status != null) {
            w.eq("publish_status", status);
        }
        if (keyword != null && !keyword.isEmpty()) w.like("title", keyword);
        w.orderByDesc("create_time");
        Page<SysNotice> p = mapper.selectPage(new Page<>(page, Math.min(size, 100)), w);
        return Result.ok(PageResult.of(p));
    }

    @GetMapping("/{id}")
    public Result<SysNotice> detail(@PathVariable Long id) {
        SysNotice n = mapper.selectById(id);
        if (n == null) throw new BizException(404, "公告不存在");
        return Result.ok(n);
    }

    @PostMapping
    @OpLog(module = "公告管理", action = "新增公告")
    public Result<SysNotice> add(@RequestBody SysNotice body) {
        UserContext.requireRole("admin");
        if (body.getTitle() == null || body.getTitle().trim().isEmpty()) throw new BizException("请填写公告标题");
        if (body.getContent() == null || body.getContent().trim().isEmpty()) throw new BizException("请填写公告正文");
        body.setCreateBy(UserContext.id());
        body.setCreateTime(LocalDateTime.now());
        if (body.getPublishStatus() == null) body.setPublishStatus(0);
        if (body.getPublishStatus() == 1) body.setPublishAt(LocalDateTime.now());
        mapper.insert(body);
        return Result.ok(body);
    }

    @PutMapping("/{id}")
    @OpLog(module = "公告管理", action = "修改公告")
    public Result<Void> update(@PathVariable Long id, @RequestBody SysNotice body) {
        UserContext.requireRole("admin");
        SysNotice old = mapper.selectById(id);
        if (old == null) throw new BizException(404, "公告不存在");
        body.setId(id);
        // 首次发布时补发布时间
        if (body.getPublishStatus() != null && body.getPublishStatus() == 1 && old.getPublishAt() == null) {
            body.setPublishAt(LocalDateTime.now());
        }
        mapper.updateById(body);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "公告管理", action = "删除公告")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("admin");
        mapper.deleteById(id);
        return Result.ok();
    }

    /** 首页/门户展示：最近 5 条已发布公告 */
    @GetMapping("/latest")
    public Result<List<SysNotice>> latest() {
        QueryWrapper<SysNotice> w = new QueryWrapper<SysNotice>()
                .eq("publish_status", 1)
                .orderByDesc("publish_at")
                .last("limit 5");
        return Result.ok(mapper.selectList(w));
    }
}
