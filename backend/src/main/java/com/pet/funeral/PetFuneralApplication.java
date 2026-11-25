package com.pet.funeral;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * 宠物殡葬与纪念服务管理系统 · 启动类
 *
 * 端口 8082（通道 3），数据库 new_034，上传目录 ./uploads。
 */
@SpringBootApplication
@MapperScan("com.pet.funeral.mapper")
@EnableScheduling
public class PetFuneralApplication {
    public static void main(String[] args) {
        SpringApplication.run(PetFuneralApplication.class, args);
    }
}
