package com.pet.funeral.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.pet.funeral.entity.ServiceOrder;
import org.apache.ibatis.annotations.Mapper;

/** 一次殡葬服务的安排 Mapper */
@Mapper
public interface ServiceOrderMapper extends BaseMapper<ServiceOrder> {
}
