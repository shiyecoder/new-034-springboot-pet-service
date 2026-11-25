package com.pet.funeral.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.pet.funeral.entity.*;
import com.pet.funeral.mapper.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.time.temporal.ChronoUnit;
import java.util.List;

/**
 * 纪念日与寄存到期提醒。
 *
 * 每天 08:00 扫一遍（也可由管理端「立即扫描」手动触发）：
 * 1) 寄存到期前 30 天 → 提醒续费；
 * 2) 逾期 90 天 → 按无主处理预警，需两次通知，因此第一次预警后 remind_count+1，第二次才标记可处理；
 * 3) 宠物生日 / 离世日 → 给开了「纪念日提醒」的纪念页推送。
 *
 * 重复保护：同一 target + 同一类型 + 同一天只写一条 remind_log。
 */
@Service
public class RemindScheduler {

    private static final Logger log = LoggerFactory.getLogger(RemindScheduler.class);

    @Autowired private AshStorageMapper storageMapper;
    @Autowired private CremationMapper cremationMapper;
    @Autowired private ServiceOrderMapper orderMapper;
    @Autowired private PetMapper petMapper;
    @Autowired private MemorialMapper memorialMapper;
    @Autowired private RemindLogMapper remindMapper;

    /** 每天 08:00 自动扫描 */
    @Scheduled(cron = "0 0 8 * * ?")
    public void daily() {
        try {
            int n = scan();
            log.info("每日提醒扫描完成，新增 {} 条", n);
        } catch (Exception e) {
            log.error("提醒扫描失败", e);
        }
    }

    /** 全量扫描，返回新增条数 */
    public int scan() {
        LocalDate today = LocalDate.now();
        int added = 0;
        added += scanStorage(today);
        added += scanAnniversary(today);
        return added;
    }

    private int scanStorage(LocalDate today) {
        int added = 0;
        List<AshStorage> list = storageMapper.selectList(new QueryWrapper<AshStorage>().eq("status", 1));
        for (AshStorage s : list) {
            if (s.getExpireDate() == null) continue;
            long left = ChronoUnit.DAYS.between(today, s.getExpireDate());
            Cremation c = s.getCremationId() == null ? null : cremationMapper.selectById(s.getCremationId());
            ServiceOrder o = c == null || c.getOrderId() == null ? null : orderMapper.selectById(c.getOrderId());
            Pet pet = o == null || o.getPetId() == null ? null : petMapper.selectById(o.getPetId());
            Long ownerId = o == null ? null : o.getOwnerId();
            String petName = pet == null ? "骨灰" : pet.getName();

            if (left < -90) {
                // 逾期超过 90 天，按无主处理前需要两次通知
                if (s.getRemindCount() == null || s.getRemindCount() < 2) {
                    String content = "寄存位 " + s.getPosition() + " 的 " + petName
                            + " 已逾期 " + (-left) + " 天，可启动无主处理流程（第 "
                            + ((s.getRemindCount() == null ? 0 : s.getRemindCount()) + 1) + " 次通知）";
                    if (addIfAbsent(today, 3, s.getId(), petName, ownerId, content)) added++;
                    AshStorage upd = new AshStorage();
                    upd.setId(s.getId());
                    upd.setRemindCount((s.getRemindCount() == null ? 0 : s.getRemindCount()) + 1);
                    storageMapper.updateById(upd);
                }
            } else if (left <= 30) {
                String content = "寄存位 " + s.getPosition() + " 的 " + petName + " 将于 "
                        + s.getExpireDate() + " 到期（剩余 " + Math.max(left, 0) + " 天），请提醒宠主续费";
                if (addIfAbsent(today, 3, s.getId(), petName, ownerId, content)) added++;
            }
        }
        return added;
    }

    private int scanAnniversary(LocalDate today) {
        int added = 0;
        List<Memorial> list = memorialMapper.selectList(new QueryWrapper<Memorial>()
                .eq("anniversary_remind", 1));
        for (Memorial m : list) {
            Pet pet = m.getPetId() == null ? null : petMapper.selectById(m.getPetId());
            if (pet == null) continue;
            if (pet.getBirthDate() != null
                    && pet.getBirthDate().getMonthValue() == today.getMonthValue()
                    && pet.getBirthDate().getDayOfMonth() == today.getDayOfMonth()) {
                int years = today.getYear() - pet.getBirthDate().getYear();
                String content = "今天是 " + pet.getName() + " 的生日，如果它还在，今年 " + years + " 岁";
                if (addIfAbsent(today, 1, m.getId(), pet.getName(), m.getOwnerId(), content)) added++;
            }
            if (pet.getPassDate() != null
                    && pet.getPassDate().getMonthValue() == today.getMonthValue()
                    && pet.getPassDate().getDayOfMonth() == today.getDayOfMonth()) {
                int years = today.getYear() - pet.getPassDate().getYear();
                String content = "今天是 " + pet.getName() + " 离开的第 " + years + " 年，纪念页还在等你";
                if (addIfAbsent(today, 2, m.getId(), pet.getName(), m.getOwnerId(), content)) added++;
            }
        }
        return added;
    }

    /** 同一对象同类型当天只记一条 */
    private boolean addIfAbsent(LocalDate today, int type, Long targetId, String targetName,
                                Long ownerId, String content) {
        Long exist = remindMapper.selectCount(new QueryWrapper<RemindLog>()
                .eq("remind_type", type).eq("target_id", targetId).eq("remind_date", today));
        if (exist != null && exist > 0) return false;
        RemindLog r = new RemindLog();
        r.setRemindType(type);
        r.setTargetId(targetId);
        r.setTargetName(targetName);
        r.setOwnerId(ownerId);
        r.setRemindDate(today);
        r.setContent(content);
        r.setChannel("站内");
        r.setStatus(0);
        r.setCreateTime(LocalDateTime.now());
        remindMapper.insert(r);
        return true;
    }

    public String todayText() {
        return LocalDate.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd"));
    }
}
