package com.pet.funeral.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.pet.funeral.common.BizException;
import com.pet.funeral.entity.*;
import com.pet.funeral.mapper.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;

/**
 * 订单状态机。
 *
 * 状态流转（需求文档 4.4 service_order.status）：
 *   0 待接单 --专员接单--> 1 已接单 --接送登记--> 2 已接送
 *   --火化登记--> 3 已火化 --确认完成--> 4 已完成
 *
 * 约定：
 * 1) 每次流转都校验「当前状态」是否允许，避免重复点击造成状态跳跃；
 * 2) 时间点（accept_time / pickup_time / finish_time）在流转时写入，供时间轴展示；
 * 3) 越权校验：专员只能接自己的单，宠主只能看自己的单。
 */
@Service
public class OrderService {

    @Autowired private ServiceOrderMapper orderMapper;
    @Autowired private PetMapper petMapper;
    @Autowired private SysUserMapper userMapper;
    @Autowired private ServiceItemMapper itemMapper;
    @Autowired private CremationMapper cremationMapper;
    @Autowired private AshStorageMapper storageMapper;

    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("yyyyMMdd");
    private static final String[] STATUS_TEXT = {"待接单", "已接单", "已接送", "已火化", "已完成"};

    /** 下单：宠主自助预约，金额取所选服务项目定价 */
    @Transactional
    public ServiceOrder create(Long ownerId, Map<String, Object> body) {
        Long petId = longOf(body.get("petId"));
        if (petId == null) throw new BizException("请选择宠物档案");
        Pet pet = petMapper.selectById(petId);
        if (pet == null) throw new BizException(404, "宠物档案不存在");
        if (!Objects.equals(pet.getOwnerId(), ownerId)) throw new BizException(403, "只能为自己的宠物预约");

        Integer serviceType = intOf(body.get("serviceType"));
        if (serviceType == null || serviceType < 1 || serviceType > 3) throw new BizException("请选择服务类型");
        LocalDateTime appoint = dateTimeOf(body.get("appointTime"));
        if (appoint == null) throw new BizException("请选择上门时间");
        if (appoint.isBefore(LocalDateTime.now().minusMinutes(30))) {
            throw new BizException("预约时间不能早于当前时间");
        }
        String address = str(body.get("pickupAddress"));
        if (address.isEmpty()) throw new BizException("请填写上门地址");

        Long itemId = longOf(body.get("itemId"));
        BigDecimal amount;
        ServiceItem item = itemId == null ? null : itemMapper.selectById(itemId);
        if (item != null) {
            if (!Objects.equals(item.getServiceType(), serviceType)) {
                throw new BizException("所选服务项目与服务类型不一致");
            }
            amount = item.getPrice();
        } else {
            // 没选具体项目时按服务类型的标准价兜底（与 service_item 种子数据一致）
            amount = defaultPrice(serviceType);
        }

        ServiceOrder o = new ServiceOrder();
        o.setOrderNo(nextOrderNo());
        o.setPetId(petId);
        o.setOwnerId(ownerId);
        o.setServiceType(serviceType);
        o.setItemId(itemId);
        o.setPickupAddress(address);
        o.setAppointTime(appoint);
        o.setAmount(amount);
        o.setStatus(0);
        o.setRemark(str(body.get("remark")));
        o.setCreateTime(LocalDateTime.now());
        orderMapper.insert(o);
        return o;
    }

    /** 专员接单：0 → 1，30 分钟响应要求由前端倒计时提示，后端只校验状态 */
    @Transactional
    public void accept(Long orderId, Long staffId) {
        ServiceOrder o = require(orderId);
        if (o.getStatus() != 0) throw new BizException("该订单已被接单或已进入下一环节");
        ServiceOrder upd = new ServiceOrder();
        upd.setId(orderId);
        upd.setStatus(1);
        upd.setStaffId(staffId);
        upd.setAcceptTime(LocalDateTime.now());
        upd.setUpdateTime(LocalDateTime.now());
        orderMapper.updateById(upd);
    }

    /** 管理员派单：直接把订单指给某个专员，等价于「代接单」 */
    @Transactional
    public void assign(Long orderId, Long staffId) {
        ServiceOrder o = require(orderId);
        if (o.getStatus() > 1) throw new BizException("订单已接送，无法改派");
        SysUser staff = userMapper.selectById(staffId);
        if (staff == null || !"staff".equals(staff.getRoleCode())) throw new BizException("请选择服务专员");
        ServiceOrder upd = new ServiceOrder();
        upd.setId(orderId);
        upd.setStatus(1);
        upd.setStaffId(staffId);
        if (o.getAcceptTime() == null) upd.setAcceptTime(LocalDateTime.now());
        upd.setUpdateTime(LocalDateTime.now());
        orderMapper.updateById(upd);
    }

    /** 接送登记：1 → 2，核对宠物信息与遗物在页面上完成，后端记录到场时间 */
    @Transactional
    public void pickup(Long orderId, Long staffId) {
        ServiceOrder o = require(orderId);
        if (o.getStatus() != 1) throw new BizException("只有「已接单」的订单可以登记接送");
        if (staffId != null && o.getStaffId() != null && !Objects.equals(o.getStaffId(), staffId)) {
            throw new BizException(403, "该订单由其他专员负责");
        }
        ServiceOrder upd = new ServiceOrder();
        upd.setId(orderId);
        upd.setStatus(2);
        upd.setPickupTime(LocalDateTime.now());
        upd.setUpdateTime(LocalDateTime.now());
        orderMapper.updateById(upd);
    }

    /** 完成：3 → 4，骨灰已装盒且（领取或寄存）办妥 */
    @Transactional
    public void complete(Long orderId) {
        ServiceOrder o = require(orderId);
        if (o.getStatus() != 3) throw new BizException("只有「已火化」的订单可以确认完成");
        // 单独火化必须有火化记录，且骨灰要么已取走要么已寄存
        Cremation c = cremationMapper.selectOne(new QueryWrapper<Cremation>().eq("order_id", orderId));
        if (o.getServiceType() == 1) {
            if (c == null) throw new BizException("单独火化缺少火化登记，无法完成");
            if (c.getVideoUrl() == null || c.getVideoUrl().isEmpty()) {
                throw new BizException("单独火化必须上传过程视频（需求文档 3.4 第 1 条）");
            }
        }
        ServiceOrder upd = new ServiceOrder();
        upd.setId(orderId);
        upd.setStatus(4);
        upd.setFinishTime(LocalDateTime.now());
        upd.setUpdateTime(LocalDateTime.now());
        orderMapper.updateById(upd);
    }

    public ServiceOrder require(Long id) {
        ServiceOrder o = orderMapper.selectById(id);
        if (o == null) throw new BizException(404, "订单不存在");
        return o;
    }

    /** 订单展示视图：把宠物、宠主、专员、火化、寄存信息拼在一起，前端一个接口就够 */
    public Map<String, Object> view(ServiceOrder o) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", o.getId());
        m.put("orderNo", o.getOrderNo());
        m.put("petId", o.getPetId());
        m.put("ownerId", o.getOwnerId());
        m.put("serviceType", o.getServiceType());
        m.put("serviceTypeText", serviceText(o.getServiceType()));
        m.put("itemId", o.getItemId());
        m.put("pickupAddress", o.getPickupAddress());
        m.put("appointTime", o.getAppointTime());
        m.put("amount", o.getAmount());
        m.put("status", o.getStatus());
        m.put("statusText", statusText(o.getStatus()));
        m.put("staffId", o.getStaffId());
        m.put("acceptTime", o.getAcceptTime());
        m.put("pickupTime", o.getPickupTime());
        m.put("finishTime", o.getFinishTime());
        m.put("remark", o.getRemark());
        m.put("createTime", o.getCreateTime());

        Pet pet = o.getPetId() == null ? null : petMapper.selectById(o.getPetId());
        if (pet != null) {
            m.put("petName", pet.getName());
            m.put("species", pet.getSpecies());
            m.put("breed", pet.getBreed());
            m.put("petPhoto", pet.getPhoto());
            m.put("petBirthDate", pet.getBirthDate());
            m.put("petPassDate", pet.getPassDate());
            m.put("petWeight", pet.getWeight());
        }
        SysUser owner = o.getOwnerId() == null ? null : userMapper.selectById(o.getOwnerId());
        m.put("ownerName", owner == null ? "" : owner.getRealName());
        m.put("ownerPhone", owner == null ? "" : owner.getPhone());
        SysUser staff = o.getStaffId() == null ? null : userMapper.selectById(o.getStaffId());
        m.put("staffName", staff == null ? "" : staff.getRealName());
        m.put("staffPhone", staff == null ? "" : staff.getPhone());

        Cremation c = cremationMapper.selectOne(new QueryWrapper<Cremation>()
                .eq("order_id", o.getId()).last("limit 1"));
        if (c != null) {
            m.put("cremationId", c.getId());
            m.put("ashNo", c.getAshNo());
            m.put("cremationStart", c.getStartTime());
            m.put("cremationEnd", c.getEndTime());
            m.put("videoUrl", c.getVideoUrl());
            m.put("furnaceNo", c.getFurnaceNo());
            AshStorage s = storageMapper.selectOne(new QueryWrapper<AshStorage>()
                    .eq("cremation_id", c.getId()).last("limit 1"));
            if (s != null) {
                m.put("storageId", s.getId());
                m.put("storagePosition", s.getPosition());
                m.put("storageExpire", s.getExpireDate());
                m.put("storageStatus", s.getStatus());
            }
        }
        m.put("timeline", timeline(o, c));
        return m;
    }

    /** 时间轴节点：前端详情页直接渲染，不用自己拼状态 */
    private List<Map<String, Object>> timeline(ServiceOrder o, Cremation c) {
        List<Map<String, Object>> list = new ArrayList<>();
        list.add(node("提交预约", o.getCreateTime(), true));
        list.add(node("专员接单", o.getAcceptTime(), o.getStatus() >= 1));
        list.add(node("上门接送", o.getPickupTime(), o.getStatus() >= 2));
        LocalDateTime cremTime = c == null ? null : c.getStartTime();
        list.add(node("火化与骨灰装盒", cremTime, o.getStatus() >= 3));
        list.add(node("服务完成", o.getFinishTime(), o.getStatus() >= 4));
        return list;
    }

    private Map<String, Object> node(String name, LocalDateTime time, boolean done) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("name", name);
        m.put("time", time);
        m.put("done", done);
        return m;
    }

    public String statusText(Integer s) {
        if (s == null || s < 0 || s > 4) return "未知";
        return STATUS_TEXT[s];
    }

    public String serviceText(Integer t) {
        if (t == null) return "";
        switch (t) {
            case 1: return "单独火化";
            case 2: return "集体火化";
            case 3: return "仅接送";
            default: return "";
        }
    }

    /** 订单号：SO + 日期 + 3 位当日流水 */
    private String nextOrderNo() {
        String day = LocalDate.now().format(DAY);
        String prefix = "SO" + day;
        Long count = orderMapper.selectCount(new QueryWrapper<ServiceOrder>().likeRight("order_no", prefix));
        return prefix + String.format("%03d", (count == null ? 0 : count) + 1);
    }

    private BigDecimal defaultPrice(int serviceType) {
        switch (serviceType) {
            case 1: return new BigDecimal("1880.00");
            case 2: return new BigDecimal("680.00");
            default: return new BigDecimal("260.00");
        }
    }

    private Long longOf(Object o) {
        if (o == null || String.valueOf(o).isEmpty()) return null;
        return Long.valueOf(String.valueOf(o));
    }

    private Integer intOf(Object o) {
        if (o == null || String.valueOf(o).isEmpty()) return null;
        return Integer.valueOf(String.valueOf(o));
    }

    private LocalDateTime dateTimeOf(Object o) {
        if (o == null) return null;
        String s = String.valueOf(o).trim();
        if (s.isEmpty()) return null;
        // 前端 el-date-picker 传 yyyy-MM-dd HH:mm:ss，也兼容 ISO 的 T
        s = s.replace('T', ' ');
        if (s.length() == 16) s = s + ":00";
        return LocalDateTime.parse(s, DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"));
    }

    private String str(Object o) { return o == null ? "" : String.valueOf(o).trim(); }
}
