package com.pet.funeral.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.pet.funeral.entity.Cremation;
import org.apache.ibatis.annotations.Mapper;

/** 火化过程与骨灰编号 Mapper */
@Mapper
public interface CremationMapper extends BaseMapper<Cremation> {
}
