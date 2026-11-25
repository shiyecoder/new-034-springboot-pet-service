package com.pet.funeral.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.pet.funeral.entity.*;
import com.pet.funeral.mapper.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.*;

/**
 * 数据看板统计。
 *
 * 做法：把明细一次查出、在 Java 里分组。本项目单表数据量在千级，
 * 这样比写 6 段统计 SQL 更容易维护，也避免并发下的慢查询。
 */
@Service
public class StatService {

    @Autowired private ServiceOrderMapper orderMapper;
    @Autowired private PetMapper petMapper;
    @Autowired private CremationMapper cremationMapper;
    @Autowired private AshStorageMapper storageMapper;
    @Autowired private MemorialMapper memorialMapper;
    @Autowired private GoodsOrderMapper goodsOrderMapper;
    @Autowired private SysUserMapper userMapper;
    @Autowired private RemindLogMapper remindMapper;

    private static final DateTimeFormatter MD = DateTimeFormatter.ofPattern("MM-dd");
    private static final DateTimeFormatter YM = DateTimeFormatter.ofPattern("yyyy-MM");
    private static final String[] STATUS = {"待接单", "已接单", "已接送", "已火化", "已完成"};

    /** 管理端首页：6 个 KPI + 6 个图表数据 */
    public Map<String, Object> dashboard() {
        LocalDate today = LocalDate.now();
        List<ServiceOrder> orders = orderMapper.selectList(new QueryWrapper<>());
        List<AshStorage> storages = storageMapper.selectList(new QueryWrapper<>());
        List<Memorial> memorials = memorialMapper.selectList(new QueryWrapper<>());

        long todayOrders = orders.stream()
                .filter(o -> o.getCreateTime() != null && o.getCreateTime().toLocalDate().equals(today))
                .count();
        long waitAccept = count(orders, 0);
        long inTransit = count(orders, 1) + count(orders, 2) + count(orders, 3);
        BigDecimal monthRevenue = BigDecimal.ZERO;
        YearMonth ym = YearMonth.from(today);
        for (ServiceOrder o : orders) {
            if (o.getCreateTime() != null && YearMonth.from(o.getCreateTime()).equals(ym)) {
                monthRevenue = monthRevenue.add(o.getAmount() == null ? BigDecimal.ZERO : o.getAmount());
            }
        }
        long storing = storages.stream().filter(s -> s.getStatus() != null && s.getStatus() == 1).count();
        long expiring30 = storages.stream()
                .filter(s -> s.getStatus() != null && s.getStatus() == 1 && s.getExpireDate() != null)
                .filter(s -> {
                    long d = ChronoUnit.DAYS.between(today, s.getExpireDate());
                    return d >= 0 && d <= 30;
                }).count();
        long views = memorials.stream().mapToLong(m -> m.getViewCount() == null ? 0 : m.getViewCount()).sum();

        Map<String, Object> kpi = new LinkedHashMap<>();
        kpi.put("todayOrders", todayOrders);
        kpi.put("waitAccept", waitAccept);
        kpi.put("inTransit", inTransit);
        kpi.put("monthRevenue", monthRevenue);
        kpi.put("storing", storing);
        kpi.put("expiring30", expiring30);
        kpi.put("memorialCount", memorials.size());
        kpi.put("memorialViews", views);
        kpi.put("petCount", petMapper.selectCount(new QueryWrapper<>()));

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("kpi", kpi);
        data.put("orderTrend", orderTrend(orders, today));
        data.put("servicePie", servicePie(orders));
        data.put("revenueByMonth", revenueByMonth(orders, today));
        data.put("crematorWorkload", crematorWorkload());
        data.put("storageExpire", storageExpire(storages, today));
        data.put("statusFunnel", statusFunnel(orders));
        data.put("profitByType", profitByType(orders));
        data.put("remindPending", remindMapper.selectCount(new QueryWrapper<RemindLog>().eq("status", 0)));
        return data;
    }

    /** 近 7 日订单量 */
    private List<Map<String, Object>> orderTrend(List<ServiceOrder> orders, LocalDate today) {
        List<Map<String, Object>> list = new ArrayList<>();
        for (int i = 6; i >= 0; i--) {
            LocalDate d = today.minusDays(i);
            long n = orders.stream()
                    .filter(o -> o.getCreateTime() != null && o.getCreateTime().toLocalDate().equals(d))
                    .count();
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("date", d.format(MD));
            m.put("count", n);
            list.add(m);
        }
        return list;
    }

    /** 服务类型占比 */
    private List<Map<String, Object>> servicePie(List<ServiceOrder> orders) {
        String[] names = {"单独火化", "集体火化", "仅接送"};
        List<Map<String, Object>> list = new ArrayList<>();
        for (int i = 1; i <= 3; i++) {
            final int t = i;
            long n = orders.stream().filter(o -> o.getServiceType() != null && o.getServiceType() == t).count();
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("name", names[i - 1]);
            m.put("value", n);
            list.add(m);
        }
        return list;
    }

    /** 近 6 个月营收 */
    private List<Map<String, Object>> revenueByMonth(List<ServiceOrder> orders, LocalDate today) {
        List<Map<String, Object>> list = new ArrayList<>();
        YearMonth base = YearMonth.from(today);
        for (int i = 5; i >= 0; i--) {
            YearMonth ym = base.minusMonths(i);
            BigDecimal sum = BigDecimal.ZERO;
            for (ServiceOrder o : orders) {
                if (o.getCreateTime() != null && YearMonth.from(o.getCreateTime()).equals(ym)) {
                    sum = sum.add(o.getAmount() == null ? BigDecimal.ZERO : o.getAmount());
                }
            }
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("month", ym.format(YM));
            m.put("amount", sum);
            list.add(m);
        }
        return list;
    }

    /** 火化师工作量（按火化记录数） */
    private List<Map<String, Object>> crematorWorkload() {
        List<Cremation> all = cremationMapper.selectList(new QueryWrapper<>());
        Map<Long, Long> countByUser = new LinkedHashMap<>();
        for (Cremation c : all) {
            if (c.getCrematorId() == null) continue;
            countByUser.merge(c.getCrematorId(), 1L, Long::sum);
        }
        List<Map<String, Object>> list = new ArrayList<>();
        countByUser.entrySet().stream()
                .sorted((a, b) -> Long.compare(b.getValue(), a.getValue()))
                .limit(6)
                .forEach(e -> {
                    SysUser u = userMapper.selectById(e.getKey());
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("name", u == null ? "未知" : u.getRealName());
                    m.put("count", e.getValue());
                    list.add(m);
                });
        return list;
    }

    /** 寄存到期分布：30 天内 / 31-90 天 / 90 天以上 / 已逾期 */
    private List<Map<String, Object>> storageExpire(List<AshStorage> storages, LocalDate today) {
        long within30 = 0, within90 = 0, beyond = 0, overdue = 0;
        for (AshStorage s : storages) {
            if (s.getStatus() == null || s.getStatus() != 1 || s.getExpireDate() == null) continue;
            long d = ChronoUnit.DAYS.between(today, s.getExpireDate());
            if (d < 0) overdue++;
            else if (d <= 30) within30++;
            else if (d <= 90) within90++;
            else beyond++;
        }
        List<Map<String, Object>> list = new ArrayList<>();
        list.add(kv("30 天内到期", within30));
        list.add(kv("31-90 天", within90));
        list.add(kv("90 天以上", beyond));
        list.add(kv("已逾期", overdue));
        return list;
    }

    /** 订单状态漏斗 */
    private List<Map<String, Object>> statusFunnel(List<ServiceOrder> orders) {
        List<Map<String, Object>> list = new ArrayList<>();
        for (int i = 0; i <= 4; i++) {
            final int s = i;
            long n = orders.stream().filter(o -> o.getStatus() != null && o.getStatus() == s).count();
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("name", STATUS[i]);
            m.put("value", n);
            list.add(m);
        }
        return list;
    }

    /** 各类服务营收对比 */
    private List<Map<String, Object>> profitByType(List<ServiceOrder> orders) {
        String[] names = {"单独火化", "集体火化", "仅接送"};
        List<Map<String, Object>> list = new ArrayList<>();
        for (int i = 1; i <= 3; i++) {
            final int t = i;
            BigDecimal sum = BigDecimal.ZERO;
            for (ServiceOrder o : orders) {
                if (o.getServiceType() != null && o.getServiceType() == t) {
                    sum = sum.add(o.getAmount() == null ? BigDecimal.ZERO : o.getAmount());
                }
            }
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("name", names[i - 1]);
            m.put("value", sum);
            list.add(m);
        }
        return list;
    }

    /** 专员 / 火化师工作台：只统计与自己相关的数 */
    public Map<String, Object> workbench(Long userId, String roleCode) {
        Map<String, Object> data = new LinkedHashMap<>();
        LocalDate today = LocalDate.now();
        if ("staff".equals(roleCode)) {
            List<ServiceOrder> mine = orderMapper.selectList(new QueryWrapper<ServiceOrder>()
                    .eq("staff_id", userId));
            long todayDone = mine.stream()
                    .filter(o -> o.getFinishTime() != null && o.getFinishTime().toLocalDate().equals(today))
                    .count();
            long inTransit = mine.stream().filter(o -> o.getStatus() != null && (o.getStatus() == 1 || o.getStatus() == 2)).count();
            data.put("pool", orderMapper.selectCount(new QueryWrapper<ServiceOrder>().eq("status", 0)));
            data.put("mine", mine.size());
            data.put("inTransit", inTransit);
            data.put("todayDone", todayDone);
        } else if ("cremator".equals(roleCode)) {
            List<Cremation> mine = cremationMapper.selectList(new QueryWrapper<Cremation>()
                    .eq("cremator_id", userId));
            long todayDone = mine.stream()
                    .filter(c -> c.getStartTime() != null && c.getStartTime().toLocalDate().equals(today))
                    .count();
            long noVideo = mine.stream()
                    .filter(c -> c.getVideoUrl() == null || c.getVideoUrl().isEmpty()).count();
            data.put("waiting", orderMapper.selectCount(new QueryWrapper<ServiceOrder>().eq("status", 2)));
            data.put("total", mine.size());
            data.put("todayDone", todayDone);
            data.put("noVideo", noVideo);
            data.put("lastAshNo", mine.isEmpty() ? "" : mine.get(mine.size() - 1).getAshNo());
        } else if ("owner".equals(roleCode)) {
            data.put("pets", petMapper.selectCount(new QueryWrapper<Pet>().eq("owner_id", userId)));
            data.put("orders", orderMapper.selectCount(new QueryWrapper<ServiceOrder>().eq("owner_id", userId)));
            data.put("activeOrders", orderMapper.selectCount(new QueryWrapper<ServiceOrder>()
                    .eq("owner_id", userId).in("status", 0, 1, 2, 3)));
            data.put("memorials", memorialMapper.selectCount(new QueryWrapper<Memorial>().eq("owner_id", userId)));
            data.put("goodsOrders", goodsOrderMapper.selectCount(new QueryWrapper<GoodsOrder>().eq("owner_id", userId)));
        }
        return data;
    }

    private Map<String, Object> kv(String name, long value) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("name", name);
        m.put("value", value);
        return m;
    }

    private long count(List<ServiceOrder> orders, int status) {
        return orders.stream().filter(o -> o.getStatus() != null && o.getStatus() == status).count();
    }
}
