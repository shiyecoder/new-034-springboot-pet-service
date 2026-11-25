package com.pet.funeral.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.pet.funeral.entity.Pet;
import org.apache.ibatis.annotations.Mapper;

/** 离世宠物的档案 Mapper */
@Mapper
public interface PetMapper extends BaseMapper<Pet> {
}
