package com.pet.funeral.controller;

import com.pet.funeral.common.Result;
import org.springframework.web.bind.annotation.*;

import java.util.*;

/**
 * 字典接口：前端下拉框统一从这里取，避免各页面硬编码中文枚举。
 * 需求文档 4.1 约定「状态字段统一 tinyint，不用英文枚举入库」，所以字典即状态码的中文映射。
 */
@RestController
@RequestMapping("/api/dict")
public class DictController {

    private static final Map<String, List<Map<String, Object>>> DICT = new LinkedHashMap<>();

    static {
        DICT.put("species", items("犬", "犬", "猫", "猫", "其他", "其他"));
        DICT.put("serviceType", items("1", "单独火化", "2", "集体火化", "3", "仅接送"));
        DICT.put("orderStatus", items(
                "0", "待接单", "1", "已接单", "2", "已接送", "3", "已火化", "4", "已完成"));
        DICT.put("storageStatus", items("1", "寄存中", "2", "已取走", "3", "已到期"));
        DICT.put("goodsStatus", items("0", "待确认", "1", "制作中", "2", "已发货", "3", "已完成"));
        DICT.put("remindType", items("1", "生日提醒", "2", "忌日提醒", "3", "寄存到期"));
        DICT.put("goodsCategory", items("骨灰饰品", "骨灰饰品", "爪印定制", "爪印定制",
                "纪念相框", "纪念相框", "毛发纪念", "毛发纪念"));
        DICT.put("noticeStatus", items("0", "草稿", "1", "已发布", "2", "已下线"));
        DICT.put("roleCode", items("admin", "管理员", "staff", "服务专员",
                "cremator", "火化师", "owner", "宠主"));
    }

    /** 兼容两种写法，值必须按字符串传，避免前端 select 的 number/string 比较问题 */
    private static List<Map<String, Object>> items(String... kv) {
        List<Map<String, Object>> list = new ArrayList<>();
        for (int i = 0; i < kv.length; i += 2) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("value", kv[i]);
            m.put("label", kv[i + 1]);
            list.add(m);
        }
        return list;
    }

    @GetMapping("/{type}")
    public Result<List<Map<String, Object>>> get(@PathVariable String type) {
        return Result.ok(DICT.getOrDefault(type, Collections.emptyList()));
    }

    /** 一次性取全部字典，减少前端首屏请求数 */
    @GetMapping("/all")
    public Result<Map<String, List<Map<String, Object>>>> all() {
        return Result.ok(DICT);
    }
}
