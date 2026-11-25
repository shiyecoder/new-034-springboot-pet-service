-- ============================================================
-- 宠物殡葬与纪念服务管理系统（NEW-034）数据库脚本
-- MySQL 8.0 / InnoDB / utf8mb4
-- 说明：主键统一 bigint 自增，业务编号另设 xxx_no；
--       金额 decimal(10,2)，状态 tinyint，逻辑删除 deleted；
--       测试数据跨 2026-05 ~ 2026-11 六个月，各状态均有覆盖。
-- ============================================================
DROP DATABASE IF EXISTS `new_034`;
CREATE DATABASE `new_034` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE `new_034`;
SET NAMES utf8mb4;


-- 1. 统一账号表（role_code 区分角色）
CREATE TABLE `sys_user` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `username` varchar(50) NOT NULL COMMENT '登录账号',
  `password` varchar(100) NOT NULL COMMENT 'BCrypt 密文',
  `real_name` varchar(50) DEFAULT NULL COMMENT '真实姓名',
  `phone` varchar(20) DEFAULT NULL COMMENT '手机号',
  `avatar` varchar(255) DEFAULT NULL COMMENT '头像地址',
  `role_code` varchar(30) NOT NULL COMMENT '角色：admin/staff/cremator/owner',
  `title` varchar(30) DEFAULT NULL COMMENT '岗位',
  `org_name` varchar(80) DEFAULT NULL COMMENT '所属服务站',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '1 正常 0 禁用',
  `last_login_at` datetime DEFAULT NULL COMMENT '最后登录时间',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_username` (`username`),
  UNIQUE KEY `uk_phone` (`phone`),
  KEY `idx_role` (`role_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='统一账号表';

-- 2. 角色表
CREATE TABLE `sys_role` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `code` varchar(30) NOT NULL COMMENT '角色编码',
  `name` varchar(50) NOT NULL COMMENT '角色名称',
  `permissions` text COMMENT '权限点 JSON 数组',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色表';

-- 3. 菜单表
CREATE TABLE `sys_menu` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `parent_id` bigint NOT NULL DEFAULT '0' COMMENT '父菜单，0 为顶级',
  `name` varchar(50) NOT NULL COMMENT '菜单名称',
  `path` varchar(100) DEFAULT NULL COMMENT '前端路由',
  `icon` varchar(50) DEFAULT NULL COMMENT '图标标识',
  `sort` int NOT NULL DEFAULT '99' COMMENT '排序号',
  `visible` tinyint NOT NULL DEFAULT '1' COMMENT '1 显示 0 隐藏',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_parent` (`parent_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='菜单表';

-- 4. 角色菜单关联
CREATE TABLE `sys_role_menu` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `role_id` bigint NOT NULL COMMENT '角色',
  `menu_id` bigint NOT NULL COMMENT '菜单',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_menu` (`role_id`,`menu_id`),
  KEY `idx_menu` (`menu_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='角色菜单关联';

-- 5. 文件表
CREATE TABLE `sys_file` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `biz_type` varchar(30) NOT NULL COMMENT '业务类型',
  `origin_name` varchar(255) NOT NULL COMMENT '原始文件名',
  `storage_path` varchar(500) NOT NULL COMMENT '存储路径',
  `file_size` bigint NOT NULL COMMENT '字节数',
  `mime_type` varchar(100) DEFAULT NULL COMMENT 'MIME 类型',
  `uploader_id` bigint DEFAULT NULL COMMENT '上传人',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '上传时间',
  PRIMARY KEY (`id`),
  KEY `idx_biz` (`biz_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='文件表';

-- 6. 公告表
CREATE TABLE `sys_notice` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `title` varchar(200) NOT NULL COMMENT '标题',
  `content` text NOT NULL COMMENT '正文',
  `target_role` varchar(30) DEFAULT NULL COMMENT '目标角色，空表示全体',
  `publish_status` tinyint NOT NULL DEFAULT '0' COMMENT '0 草稿 1 已发布 2 已下线',
  `publish_at` datetime DEFAULT NULL COMMENT '发布时间',
  `create_by` bigint DEFAULT NULL COMMENT '创建人',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_status` (`publish_status`,`publish_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='公告表';

-- 7. 操作日志表
CREATE TABLE `sys_operation_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `operator_id` bigint DEFAULT NULL COMMENT '操作人',
  `operator_name` varchar(50) DEFAULT NULL COMMENT '操作人姓名',
  `module` varchar(50) NOT NULL COMMENT '模块名',
  `action` varchar(100) NOT NULL COMMENT '操作描述',
  `request_uri` varchar(255) NOT NULL COMMENT '请求地址',
  `request_method` varchar(10) NOT NULL COMMENT '请求方法',
  `params` text COMMENT '入参快照（截断）',
  `ip` varchar(64) DEFAULT NULL COMMENT '客户端 IP',
  `cost_ms` int DEFAULT NULL COMMENT '耗时毫秒',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '发生时间',
  PRIMARY KEY (`id`),
  KEY `idx_module` (`module`),
  KEY `idx_time` (`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='操作日志表';

-- 8. 宠物档案
CREATE TABLE `pet` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `owner_id` bigint NOT NULL COMMENT '宠主',
  `name` varchar(50) NOT NULL COMMENT '宠物名',
  `species` varchar(30) NOT NULL COMMENT '种类',
  `breed` varchar(50) DEFAULT NULL COMMENT '品种',
  `birth_date` date DEFAULT NULL COMMENT '生日',
  `pass_date` date NOT NULL COMMENT '离世日期',
  `weight` decimal(5,2) DEFAULT NULL COMMENT '体重 kg',
  `photo` varchar(255) DEFAULT NULL COMMENT '照片',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注（遗物、性格）',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除',
  PRIMARY KEY (`id`),
  KEY `idx_owner` (`owner_id`),
  KEY `idx_pass` (`pass_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='宠物档案';

-- 9. 服务项目与定价
CREATE TABLE `service_item` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `name` varchar(80) NOT NULL COMMENT '项目名称',
  `service_type` tinyint NOT NULL COMMENT '1 单独火化 2 集体火化 3 仅接送',
  `price` decimal(10,2) NOT NULL COMMENT '价格',
  `duration_min` int DEFAULT NULL COMMENT '预计时长（分钟）',
  `description` varchar(500) DEFAULT NULL COMMENT '说明',
  `cover` varchar(255) DEFAULT NULL COMMENT '封面图',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '1 上架 0 下架',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_type` (`service_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='服务项目与定价';

-- 10. 服务订单
CREATE TABLE `service_order` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `order_no` varchar(32) NOT NULL COMMENT '订单号',
  `pet_id` bigint NOT NULL COMMENT '宠物',
  `owner_id` bigint NOT NULL COMMENT '宠主',
  `service_type` tinyint NOT NULL COMMENT '1 单独火化 2 集体火化 3 仅接送',
  `item_id` bigint DEFAULT NULL COMMENT '服务项目',
  `pickup_address` varchar(255) DEFAULT NULL COMMENT '接送地址',
  `appoint_time` datetime NOT NULL COMMENT '预约时间',
  `amount` decimal(10,2) NOT NULL COMMENT '金额',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '0 待接单 1 已接单 2 已接送 3 已火化 4 已完成',
  `staff_id` bigint DEFAULT NULL COMMENT '接单专员',
  `accept_time` datetime DEFAULT NULL COMMENT '接单时间',
  `pickup_time` datetime DEFAULT NULL COMMENT '接送时间',
  `finish_time` datetime DEFAULT NULL COMMENT '完成时间',
  `remark` varchar(500) DEFAULT NULL COMMENT '宠主备注',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_order_no` (`order_no`),
  KEY `idx_owner` (`owner_id`),
  KEY `idx_pet` (`pet_id`),
  KEY `idx_status` (`status`),
  KEY `idx_staff` (`staff_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='服务订单';

-- 11. 火化登记
CREATE TABLE `cremation` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `order_id` bigint NOT NULL COMMENT '订单',
  `cremator_id` bigint NOT NULL COMMENT '火化师',
  `start_time` datetime NOT NULL COMMENT '开始',
  `end_time` datetime DEFAULT NULL COMMENT '结束',
  `ash_no` varchar(32) NOT NULL COMMENT '骨灰编号（唯一）',
  `video_url` varchar(255) DEFAULT NULL COMMENT '过程视频',
  `furnace_no` varchar(30) DEFAULT NULL COMMENT '炉位',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ash_no` (`ash_no`),
  UNIQUE KEY `uk_order` (`order_id`),
  KEY `idx_cremator` (`cremator_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='火化登记';

-- 12. 骨灰寄存
CREATE TABLE `ash_storage` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `storage_no` varchar(32) NOT NULL COMMENT '寄存单号',
  `cremation_id` bigint NOT NULL COMMENT '火化记录',
  `position` varchar(30) NOT NULL COMMENT '寄存位',
  `start_date` date NOT NULL COMMENT '开始',
  `expire_date` date NOT NULL COMMENT '到期',
  `fee` decimal(10,2) NOT NULL COMMENT '费用',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '1 寄存中 2 已取走 3 已到期',
  `remind_count` int NOT NULL DEFAULT '0' COMMENT '已提醒次数',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_storage_no` (`storage_no`),
  KEY `idx_cremation` (`cremation_id`),
  KEY `idx_status_expire` (`status`,`expire_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='骨灰寄存';

-- 13. 纪念页
CREATE TABLE `memorial` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `pet_id` bigint NOT NULL COMMENT '宠物',
  `owner_id` bigint NOT NULL COMMENT '宠主',
  `title` varchar(120) DEFAULT NULL COMMENT '标题',
  `photos` text COMMENT '照片路径，逗号分隔',
  `message` text COMMENT '主人寄语',
  `anniversary_remind` tinyint NOT NULL DEFAULT '1' COMMENT '是否提醒',
  `visibility` tinyint NOT NULL DEFAULT '1' COMMENT '1 公开 0 私密',
  `view_count` int NOT NULL DEFAULT '0' COMMENT '访问量',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_pet` (`pet_id`),
  KEY `idx_owner` (`owner_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='纪念页';

-- 14. 纪念品
CREATE TABLE `memorial_goods` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `name` varchar(80) NOT NULL COMMENT '名称',
  `category` varchar(30) NOT NULL COMMENT '分类',
  `price` decimal(10,2) NOT NULL COMMENT '价格',
  `cover` varchar(255) DEFAULT NULL COMMENT '图片',
  `description` varchar(500) DEFAULT NULL COMMENT '说明',
  `stock` int NOT NULL DEFAULT '0' COMMENT '库存',
  `sales` int NOT NULL DEFAULT '0' COMMENT '销量',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '1 上架 0 下架',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_category` (`category`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='纪念品';

-- 15. 纪念品定制订单
CREATE TABLE `goods_order` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `order_no` varchar(32) NOT NULL COMMENT '订单号',
  `goods_id` bigint NOT NULL COMMENT '纪念品',
  `owner_id` bigint NOT NULL COMMENT '宠主',
  `pet_id` bigint DEFAULT NULL COMMENT '关联宠物',
  `quantity` int NOT NULL DEFAULT '1' COMMENT '数量',
  `amount` decimal(10,2) NOT NULL COMMENT '金额',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '0 待确认 1 制作中 2 已发货 3 已完成',
  `remark` varchar(500) DEFAULT NULL COMMENT '定制要求',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` tinyint NOT NULL DEFAULT '0' COMMENT '逻辑删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_go_no` (`order_no`),
  KEY `idx_owner` (`owner_id`),
  KEY `idx_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='纪念品定制订单';

-- 16. 提醒记录
CREATE TABLE `remind_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `remind_type` tinyint NOT NULL COMMENT '1 生日 2 忌日 3 寄存到期',
  `target_id` bigint NOT NULL COMMENT '关联对象',
  `target_name` varchar(80) DEFAULT NULL COMMENT '对象名称',
  `owner_id` bigint DEFAULT NULL COMMENT '接收宠主',
  `remind_date` date NOT NULL COMMENT '提醒日期',
  `content` varchar(500) DEFAULT NULL COMMENT '提醒内容',
  `channel` varchar(20) DEFAULT '站内' COMMENT '渠道',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '0 待发送 1 已发送',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_date` (`remind_date`),
  KEY `idx_owner` (`owner_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='提醒记录';


-- ---------------- 角色 ----------------
INSERT INTO `sys_role` (`id`,`code`,`name`,`permissions`,`remark`,`create_time`) VALUES (1,'admin','管理员','["stat:view","order:manage","pet:manage","cremation:manage","storage:manage","memorial:manage","goods:manage","service:manage","notice:manage","user:manage","role:manage","log:view"]','全局管理，服务定价、纪念品、寄存','2026-05-06 09:00:00');
INSERT INTO `sys_role` (`id`,`code`,`name`,`permissions`,`remark`,`create_time`) VALUES (2,'staff','服务专员','["order:accept","order:pickup","pet:view","storage:manage","notice:view"]','接单、上门接送、现场沟通','2026-05-06 09:00:00');
INSERT INTO `sys_role` (`id`,`code`,`name`,`permissions`,`remark`,`create_time`) VALUES (3,'cremator','火化师','["cremation:create","cremation:video","pet:view","notice:view"]','火化登记、骨灰装盒编号','2026-05-06 09:00:00');
INSERT INTO `sys_role` (`id`,`code`,`name`,`permissions`,`remark`,`create_time`) VALUES (4,'owner','宠主','["order:create","pet:own","memorial:own","goods:order"]','预约、查看流程、留下纪念寄语','2026-05-06 09:00:00');

-- ---------------- 菜单（visible=0 的「菜单管理」不出现在侧边栏，也不可分配） ----------------
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (1,0,'数据看板','/dashboard','chart',1,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (10,0,'业务办理',NULL,'box',10,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (11,10,'服务订单','/orders','file',11,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (12,10,'宠物档案','/pets','paw',12,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (13,10,'火化登记','/cremations','flame',13,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (14,10,'骨灰寄存','/storages','urn',14,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (20,0,'纪念服务',NULL,'heart',20,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (21,20,'纪念页','/memorials','heart',21,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (22,20,'纪念品','/goods','gift',22,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (23,20,'纪念品订单','/goods-orders','box',23,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (24,20,'服务定价','/services','chart',24,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (30,0,'系统管理',NULL,'shield',30,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (31,30,'公告管理','/notices','bell',31,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (32,30,'账号管理','/users','user',32,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (33,30,'角色管理','/roles','shield',33,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (34,30,'操作日志','/logs','log',34,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (40,30,'菜单管理','/menus','menu',40,0,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (50,0,'待接单池','/dispatch','truck',5,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (51,0,'我的在途','/my-orders','clock',6,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (60,0,'今日火化','/cremation-today','flame',7,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (61,0,'火化记录','/cremation-records','file',8,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (70,0,'寄存提醒','/reminds','bell',15,1,'2026-05-06 09:10:00');
INSERT INTO `sys_menu` (`id`,`parent_id`,`name`,`path`,`icon`,`sort`,`visible`,`create_time`) VALUES (99,0,'个人中心','/profile','user',99,1,'2026-05-06 09:10:00');

-- 角色菜单：管理员可见全部菜单；专员/火化师只给业务相关项；菜单管理(40) 不可分配
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (1,1,1);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (2,1,10);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (3,1,11);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (4,1,12);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (5,1,13);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (6,1,14);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (7,1,20);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (8,1,21);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (9,1,22);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (10,1,23);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (11,1,24);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (12,1,30);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (13,1,31);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (14,1,32);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (15,1,33);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (16,1,34);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (17,1,50);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (18,1,51);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (19,1,60);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (20,1,61);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (21,1,70);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (22,1,99);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (23,2,50);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (24,2,51);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (25,2,12);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (26,2,14);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (27,2,70);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (28,2,31);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (29,2,99);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (30,3,60);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (31,3,61);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (32,3,12);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (33,3,13);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (34,3,31);
INSERT INTO `sys_role_menu` (`id`,`role_id`,`menu_id`) VALUES (35,3,99);

-- ---------------- 账号（admin/admin123，其余 123456） ----------------
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (1,'admin','$2b$10$e4g1iA.YieOU3/T9vzGV1eGGmUMh44cMFiDqYp3sbGeGzARbqidFa','周敏','13800000001','/uploads/seed/avatar/01.jpg','admin','管理员','安宁宠物告别 · 杭州总部',1,'2026-10-31 20:00:00','2026-05-06 09:30:00','2026-05-06 09:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (2,'staff01','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','赵一鸣','13800000011','/uploads/seed/avatar/02.jpg','staff','服务专员','安宁宠物告别 · 杭州滨江服务站',1,'2026-10-31 20:00:00','2026-05-09 10:30:00','2026-05-09 10:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (3,'staff02','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','孙晓宇','13800000012','/uploads/seed/avatar/03.jpg','staff','服务专员','安宁宠物告别 · 杭州滨江服务站',1,'2026-10-31 20:00:00','2026-05-12 11:30:00','2026-05-12 11:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (4,'staff03','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','何佳','13800000013','/uploads/seed/avatar/04.jpg','staff','服务专员','安宁宠物告别 · 杭州滨江服务站',1,'2026-10-31 20:00:00','2026-05-15 12:30:00','2026-05-15 12:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (5,'cremator01','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','李国强','13800000021','/uploads/seed/avatar/05.jpg','cremator','火化师','安宁宠物告别 · 杭州火化中心',1,'2026-10-31 20:00:00','2026-05-18 13:30:00','2026-05-18 13:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (6,'cremator02','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','王海燕','13800000022','/uploads/seed/avatar/06.jpg','cremator','火化师','安宁宠物告别 · 杭州火化中心',1,'2026-10-31 20:00:00','2026-05-21 14:30:00','2026-05-21 14:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (7,'cremator03','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','陈志远','13800000023','/uploads/seed/avatar/01.jpg','cremator','火化师','安宁宠物告别 · 杭州火化中心',1,'2026-10-31 20:00:00','2026-05-24 15:30:00','2026-05-24 15:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (8,'owner01','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','林舒','13900000031','/uploads/seed/avatar/02.jpg','owner','宠主','杭州',1,'2026-10-31 20:00:00','2026-05-27 16:30:00','2026-05-27 16:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (9,'owner02','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','周景行','13900000032','/uploads/seed/avatar/03.jpg','owner','宠主','杭州',1,'2026-10-31 20:00:00','2026-05-30 17:30:00','2026-05-30 17:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (10,'owner03','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','许知远','13900000033','/uploads/seed/avatar/04.jpg','owner','宠主','杭州',1,'2026-10-31 20:00:00','2026-06-02 18:30:00','2026-06-02 18:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (11,'owner04','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','陈以宁','13900000034','/uploads/seed/avatar/05.jpg','owner','宠主','杭州',1,'2026-10-31 20:00:00','2026-06-05 19:30:00','2026-06-05 19:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (12,'owner05','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','高见','13900000035','/uploads/seed/avatar/06.jpg','owner','宠主','杭州',1,'2026-10-31 20:00:00','2026-06-08 20:30:00','2026-06-08 20:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (13,'owner06','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','沈观澜','13900000036','/uploads/seed/avatar/01.jpg','owner','宠主','杭州',1,'2026-10-31 20:00:00','2026-06-11 21:30:00','2026-06-11 21:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (14,'owner07','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','苏晚','13900000037','/uploads/seed/avatar/02.jpg','owner','宠主','杭州',1,'2026-10-31 20:00:00','2026-06-14 22:30:00','2026-06-14 22:30:00');
INSERT INTO `sys_user` (`id`,`username`,`password`,`real_name`,`phone`,`avatar`,`role_code`,`title`,`org_name`,`status`,`last_login_at`,`create_time`,`update_time`) VALUES (15,'owner08','$2b$10$0pzF5s7TSS8v/5pIujetOeaUi8aJs9/H1zIzb3k/glqLSRlGvmdSi','叶行舟','13900000038','/uploads/seed/avatar/03.jpg','owner','宠主','杭州',1,'2026-10-31 20:00:00','2026-06-17 23:30:00','2026-06-17 23:30:00');

-- ---------------- 服务项目与定价 ----------------
INSERT INTO `service_item` (`id`,`name`,`service_type`,`price`,`duration_min`,`description`,`cover`,`status`,`create_time`,`update_time`) VALUES (1,'单独火化 · 标准',1,1880.00,90,'独立炉位，全程录像，骨灰单独装盒，含市区接送','/uploads/seed/service/01.jpg',1,'2026-05-07 10:00:00','2026-09-18 10:00:00');
INSERT INTO `service_item` (`id`,`name`,`service_type`,`price`,`duration_min`,`description`,`cover`,`status`,`create_time`,`update_time`) VALUES (2,'单独火化 · 尊享（含仪式）',1,3180.00,150,'独立告别厅 30 分钟、鲜花布置、全程录像、骨灰盒升级','/uploads/seed/service/03.jpg',1,'2026-05-09 10:00:00','2026-09-18 10:00:00');
INSERT INTO `service_item` (`id`,`name`,`service_type`,`price`,`duration_min`,`description`,`cover`,`status`,`create_time`,`update_time`) VALUES (3,'单独火化 · 大型犬',1,2380.00,120,'20kg 以上适用，专用大炉位，含接送与装盒','/uploads/seed/service/01.jpg',1,'2026-05-11 10:00:00','2026-09-18 10:00:00');
INSERT INTO `service_item` (`id`,`name`,`service_type`,`price`,`duration_min`,`description`,`cover`,`status`,`create_time`,`update_time`) VALUES (4,'集体火化 · 标准',2,680.00,60,'统一炉位，不提供骨灰，可参加月度集体纪念','/uploads/seed/service/04.jpg',1,'2026-05-13 10:00:00','2026-09-18 10:00:00');
INSERT INTO `service_item` (`id`,`name`,`service_type`,`price`,`duration_min`,`description`,`cover`,`status`,`create_time`,`update_time`) VALUES (5,'集体火化 · 含纪念仪式',2,980.00,90,'集体炉位 + 集体追思会，不提供骨灰','/uploads/seed/service/01.jpg',1,'2026-05-15 10:00:00','2026-09-18 10:00:00');
INSERT INTO `service_item` (`id`,`name`,`service_type`,`price`,`duration_min`,`description`,`cover`,`status`,`create_time`,`update_time`) VALUES (6,'仅接送（市区）',3,260.00,45,'上门接运，自行安排后续处理，含专用担架与消毒','/uploads/seed/service/02.jpg',1,'2026-05-17 10:00:00','2026-09-18 10:00:00');
INSERT INTO `service_item` (`id`,`name`,`service_type`,`price`,`duration_min`,`description`,`cover`,`status`,`create_time`,`update_time`) VALUES (7,'仅接送（远郊）',3,420.00,75,'30 公里以外区域，含高速与消毒','/uploads/seed/service/02.jpg',0,'2026-05-19 10:00:00','2026-09-18 10:00:00');

-- ---------------- 宠物档案（52 条，与订单一一对应，覆盖犬/猫多个品种） ----------------
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (1,9,'豆豆','犬','拉布拉多','2018-10-14','2026-05-02',32.70,'/uploads/seed/pet/08.jpg','遗物：小毯子与项圈，家里有老人，上门请轻声','2026-04-30 21:00:00','2026-05-02 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (2,11,'黑豆','犬','拉布拉多','2010-08-22','2026-05-04',30.10,'/uploads/seed/pet/08.jpg','遗物：粉色毛毯一条','2026-05-02 21:00:00','2026-05-04 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (3,10,'可乐','犬','中华田园犬','2019-03-03','2026-05-08',17.10,'/uploads/seed/pet/03.jpg','遗物：旧项圈，需单独火化','2026-05-06 21:00:00','2026-05-08 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (4,10,'花卷','猫','布偶猫','2011-02-19','2026-05-12',5.00,'/uploads/seed/pet/04.jpg','','2026-05-10 21:00:00','2026-05-12 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (5,8,'年糕','猫','橘猫','2010-09-14','2026-05-18',6.40,'/uploads/seed/pet/06.jpg','遗物：玩具球','2026-05-16 21:00:00','2026-05-18 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (6,9,'团子','犬','金毛寻回犬','2013-02-13','2026-05-22',31.20,'/uploads/seed/pet/01.jpg','','2026-05-20 21:00:00','2026-05-22 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (7,11,'大壮','犬','金毛寻回犬','2011-05-10','2026-06-03',25.80,'/uploads/seed/pet/01.jpg','毛发留作纪念','2026-06-01 21:00:00','2026-06-03 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (8,11,'咪咪','猫','英国短毛猫','2014-11-11','2026-06-07',5.80,'/uploads/seed/pet/02.jpg','遗物：牵引绳','2026-06-05 21:00:00','2026-06-07 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (9,13,'阿黄','犬','拉布拉多','2012-12-12','2026-06-11',27.00,'/uploads/seed/pet/08.jpg','','2026-06-09 21:00:00','2026-06-11 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (10,10,'旺财','犬','柯基','2017-01-29','2026-06-15',12.20,'/uploads/seed/pet/05.jpg','遗物：小衣服两件','2026-06-13 21:00:00','2026-06-15 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (11,12,'雪球','犬','中华田园犬','2015-06-07','2026-06-21',16.70,'/uploads/seed/pet/03.jpg','遗物：小毯子与项圈，家里有老人，上门请轻声','2026-06-19 21:00:00','2026-06-21 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (12,14,'土豆','犬','拉布拉多','2014-12-25','2026-06-26',30.00,'/uploads/seed/pet/08.jpg','遗物：粉色毛毯一条','2026-06-24 21:00:00','2026-06-26 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (13,12,'芝麻','猫','布偶猫','2013-03-31','2026-07-02',5.00,'/uploads/seed/pet/04.jpg','遗物：旧项圈，需单独火化','2026-06-30 21:00:00','2026-07-02 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (14,13,'闪电','犬','金毛寻回犬','2012-12-28','2026-07-06',26.00,'/uploads/seed/pet/01.jpg','','2026-07-04 21:00:00','2026-07-06 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (15,13,'奶糖','猫','英国短毛猫','2010-09-29','2026-07-10',5.10,'/uploads/seed/pet/02.jpg','遗物：玩具球','2026-07-08 21:00:00','2026-07-10 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (16,8,'元宝','犬','萨摩耶','2013-05-09','2026-07-14',22.50,'/uploads/seed/pet/07.jpg','','2026-07-12 21:00:00','2026-07-14 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (17,15,'阿宝','犬','拉布拉多','2010-10-21','2026-07-19',26.80,'/uploads/seed/pet/08.jpg','毛发留作纪念','2026-07-17 21:00:00','2026-07-19 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (18,14,'小虎','犬','金毛寻回犬','2011-06-07','2026-07-24',28.90,'/uploads/seed/pet/01.jpg','遗物：牵引绳','2026-07-22 21:00:00','2026-07-24 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (19,8,'球球','犬','拉布拉多','2012-11-01','2026-07-29',27.80,'/uploads/seed/pet/08.jpg','','2026-07-27 21:00:00','2026-07-29 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (20,9,'桃子','猫','英国短毛猫','2019-02-27','2026-08-03',5.70,'/uploads/seed/pet/02.jpg','遗物：小衣服两件','2026-08-01 21:00:00','2026-08-03 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (21,10,'糯米','猫','橘猫','2015-05-31','2026-08-08',6.90,'/uploads/seed/pet/06.jpg','遗物：小毯子与项圈，家里有老人，上门请轻声','2026-08-06 21:00:00','2026-08-08 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (22,12,'旺仔','犬','柯基','2011-05-07','2026-08-13',13.10,'/uploads/seed/pet/05.jpg','遗物：粉色毛毯一条','2026-08-11 21:00:00','2026-08-13 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (23,11,'大福','犬','中华田园犬','2011-08-11','2026-08-18',18.10,'/uploads/seed/pet/03.jpg','遗物：旧项圈，需单独火化','2026-08-16 21:00:00','2026-08-18 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (24,8,'皮蛋','犬','金毛寻回犬','2013-03-08','2026-08-23',25.70,'/uploads/seed/pet/01.jpg','','2026-08-21 21:00:00','2026-08-23 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (25,10,'豆花','犬','萨摩耶','2010-12-03','2026-08-28',24.90,'/uploads/seed/pet/07.jpg','遗物：玩具球','2026-08-26 21:00:00','2026-08-28 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (26,14,'橘子','猫','英国短毛猫','2011-01-04','2026-09-02',5.30,'/uploads/seed/pet/02.jpg','','2026-08-31 21:00:00','2026-09-02 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (27,13,'布丁','犬','中华田园犬','2015-01-27','2026-09-07',17.80,'/uploads/seed/pet/03.jpg','毛发留作纪念','2026-09-05 21:00:00','2026-09-07 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (28,14,'小七','犬','中华田园犬','2012-12-29','2026-09-12',16.50,'/uploads/seed/pet/03.jpg','遗物：牵引绳','2026-09-10 21:00:00','2026-09-12 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (29,12,'小蓝','猫','橘猫','2017-08-06','2026-09-17',7.10,'/uploads/seed/pet/06.jpg','','2026-09-15 21:00:00','2026-09-17 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (30,15,'灰灰','犬','金毛寻回犬','2019-03-05','2026-09-22',26.00,'/uploads/seed/pet/01.jpg','遗物：小衣服两件','2026-09-20 21:00:00','2026-09-22 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (31,8,'汤圆','猫','英国短毛猫','2019-03-02','2026-09-26',4.60,'/uploads/seed/pet/02.jpg','遗物：小毯子与项圈，家里有老人，上门请轻声','2026-09-24 21:00:00','2026-09-26 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (32,14,'甜甜','猫','布偶猫','2011-01-30','2026-10-02',4.10,'/uploads/seed/pet/04.jpg','遗物：粉色毛毯一条','2026-09-30 21:00:00','2026-10-02 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (33,8,'煤球','犬','中华田园犬','2012-12-31','2026-10-06',17.70,'/uploads/seed/pet/03.jpg','遗物：旧项圈，需单独火化','2026-10-04 21:00:00','2026-10-06 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (34,15,'小豆','猫','英国短毛猫','2011-05-15','2026-10-10',4.70,'/uploads/seed/pet/02.jpg','','2026-10-08 21:00:00','2026-10-10 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (35,10,'贝贝','犬','拉布拉多','2019-03-25','2026-10-14',28.20,'/uploads/seed/pet/08.jpg','遗物：玩具球','2026-10-12 21:00:00','2026-10-14 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (36,15,'果果','犬','中华田园犬','2017-05-04','2026-10-18',17.70,'/uploads/seed/pet/03.jpg','','2026-10-16 21:00:00','2026-10-18 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (37,11,'阿呆','猫','布偶猫','2013-10-10','2026-10-21',4.20,'/uploads/seed/pet/04.jpg','毛发留作纪念','2026-10-19 21:00:00','2026-10-21 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (38,12,'米粒','犬','萨摩耶','2019-08-02','2026-10-24',23.80,'/uploads/seed/pet/07.jpg','遗物：牵引绳','2026-10-22 21:00:00','2026-10-24 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (39,9,'咖啡','犬','中华田园犬','2013-04-06','2026-10-27',15.90,'/uploads/seed/pet/03.jpg','','2026-10-25 21:00:00','2026-10-27 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (40,8,'棉花','猫','布偶猫','2019-02-20','2026-10-28',4.40,'/uploads/seed/pet/04.jpg','遗物：小衣服两件','2026-10-26 21:00:00','2026-10-28 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (41,13,'麻薯','猫','布偶猫','2013-03-27','2026-10-29',4.10,'/uploads/seed/pet/04.jpg','遗物：小毯子与项圈，家里有老人，上门请轻声','2026-10-27 21:00:00','2026-10-29 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (42,9,'雪梨','猫','布偶猫','2011-10-07','2026-10-30',5.10,'/uploads/seed/pet/04.jpg','遗物：粉色毛毯一条','2026-10-28 21:00:00','2026-10-30 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (43,14,'雪糕','犬','柯基','2015-05-22','2026-11-01',13.20,'/uploads/seed/pet/05.jpg','遗物：旧项圈，需单独火化','2026-10-30 21:00:00','2026-11-01 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (44,9,'汤包','犬','柯基','2019-07-30','2026-11-01',11.80,'/uploads/seed/pet/05.jpg','','2026-10-30 21:00:00','2026-11-01 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (45,11,'小二','犬','柯基','2015-01-08','2026-11-01',13.30,'/uploads/seed/pet/05.jpg','遗物：玩具球','2026-10-30 21:00:00','2026-11-01 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (46,10,'阿福','犬','金毛寻回犬','2011-09-08','2026-11-01',30.50,'/uploads/seed/pet/01.jpg','','2026-10-30 21:00:00','2026-11-01 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (47,12,'小可','犬','拉布拉多','2013-01-22','2026-11-01',26.80,'/uploads/seed/pet/08.jpg','毛发留作纪念','2026-10-30 21:00:00','2026-11-01 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (48,11,'花笙','猫','橘猫','2019-08-04','2026-11-01',6.90,'/uploads/seed/pet/06.jpg','遗物：牵引绳','2026-10-30 21:00:00','2026-11-01 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (49,9,'阿咪','猫','橘猫','2019-05-30','2026-11-01',6.30,'/uploads/seed/pet/06.jpg','','2026-10-30 21:00:00','2026-11-01 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (50,15,'奶球','猫','布偶猫','2013-03-02','2026-11-01',4.80,'/uploads/seed/pet/04.jpg','遗物：小衣服两件','2026-10-30 21:00:00','2026-11-01 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (51,13,'花生','犬','柯基','2013-01-16','2026-11-01',12.10,'/uploads/seed/pet/05.jpg','遗物：小毯子与项圈，家里有老人，上门请轻声','2026-10-30 21:00:00','2026-11-01 00:00:00');
INSERT INTO `pet` (`id`,`owner_id`,`name`,`species`,`breed`,`birth_date`,`pass_date`,`weight`,`photo`,`remark`,`create_time`,`update_time`) VALUES (52,15,'豆芽','犬','柯基','2015-03-27','2026-11-01',14.30,'/uploads/seed/pet/05.jpg','遗物：粉色毛毯一条','2026-10-30 21:00:00','2026-11-01 00:00:00');

-- ---------------- 服务订单（42 单，跨 2026-06 ~ 2026-11，状态 0~4 全覆盖） ----------------
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (1,'SO20260502001',1,9,1,1,'杭州市滨江区江南大道 128 号 3 幢 1602','2026-05-02 10:20:00',1880.00,4,2,'2026-05-02 09:15:00','2026-05-02 10:45:00','2026-05-02 14:45:00','希望上门时轻一点，家里有老人，麻烦先打电话。','2026-05-02 08:50:00','2026-05-02 14:45:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (2,'SO20260504001',2,11,2,4,'杭州市西湖区文三路 88 号 2 单元 501','2026-05-04 15:00:00',680.00,4,3,'2026-05-04 13:42:00','2026-05-04 15:00:00','2026-05-04 17:00:00','','2026-05-04 13:30:00','2026-05-04 17:00:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (3,'SO20260508001',3,10,1,2,'杭州市余杭区良渚文化村白鹭郡 12 幢','2026-05-08 09:30:00',3180.00,4,4,'2026-05-08 08:38:00','2026-05-08 09:55:00','2026-05-08 13:55:00','遗物有一件小毯子要一起带走。','2026-05-08 08:20:00','2026-05-08 13:55:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (4,'SO20260512001',4,10,3,6,'杭州市拱墅区莫干山路 216 号 5 楼','2026-05-12 14:00:00',260.00,4,2,'2026-05-12 12:48:00','2026-05-12 14:15:00','2026-05-12 16:15:00','请尽量安排下午。','2026-05-12 12:30:00','2026-05-12 16:15:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (5,'SO20260518001',5,8,1,1,'杭州市上城区清泰街 45 号 1 单元 702','2026-05-18 11:10:00',1880.00,4,3,'2026-05-18 10:23:00','2026-05-18 11:10:00','2026-05-18 15:10:00','','2026-05-18 10:15:00','2026-05-18 15:10:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (6,'SO20260522001',6,9,2,4,'杭州市萧山区市心北路 66 号 8 幢','2026-05-22 16:20:00',680.00,4,4,'2026-05-22 15:43:00','2026-05-22 16:28:00','2026-05-22 18:28:00','想在旁边送它最后一程。','2026-05-22 15:25:00','2026-05-22 18:28:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (7,'SO20260603001',7,11,1,3,'杭州市钱塘区学林街 8 号 3 幢 1101','2026-06-03 10:00:00',2380.00,4,2,'2026-06-03 08:48:00','2026-06-03 10:15:00','2026-06-03 13:15:00','','2026-06-03 08:30:00','2026-06-03 13:15:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (8,'SO20260607001',8,11,1,1,'杭州市临平区南苑街道新城路 99 号','2026-06-07 13:30:00',1880.00,4,3,'2026-06-07 12:28:00','2026-06-07 13:45:00','2026-06-07 15:45:00','需要发票。','2026-06-07 12:20:00','2026-06-07 15:45:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (9,'SO20260611001',9,13,2,5,'杭州市滨江区江南大道 128 号 3 幢 1602','2026-06-11 09:00:00',980.00,4,4,'2026-06-11 08:17:00','2026-06-11 09:15:00','2026-06-11 11:15:00','','2026-06-11 08:05:00','2026-06-11 11:15:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (10,'SO20260615001',10,10,3,6,'杭州市西湖区文三路 88 号 2 单元 501','2026-06-15 17:40:00',260.00,4,2,'2026-06-15 17:18:00','2026-06-15 17:48:00','2026-06-15 21:48:00','希望上门时轻一点，家里有老人，麻烦先打电话。','2026-06-15 17:00:00','2026-06-15 21:48:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (11,'SO20260621001',11,12,1,1,'杭州市余杭区良渚文化村白鹭郡 12 幢','2026-06-21 10:15:00',1880.00,4,3,'2026-06-21 09:30:00','2026-06-21 10:30:00','2026-06-21 13:30:00','','2026-06-21 09:05:00','2026-06-21 13:30:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (12,'SO20260626001',12,14,1,3,'杭州市拱墅区莫干山路 216 号 5 楼','2026-06-26 08:50:00',2380.00,4,4,'2026-06-26 07:28:00','2026-06-26 09:05:00','2026-06-26 12:05:00','遗物有一件小毯子要一起带走。','2026-06-26 07:20:00','2026-06-26 12:05:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (13,'SO20260702001',13,12,2,4,'杭州市上城区清泰街 45 号 1 单元 702','2026-07-02 14:20:00',680.00,4,2,'2026-07-02 13:52:00','2026-07-02 14:45:00','2026-07-02 16:45:00','请尽量安排下午。','2026-07-02 13:40:00','2026-07-02 16:45:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (14,'SO20260706001',14,13,1,1,'杭州市萧山区市心北路 66 号 8 幢','2026-07-06 10:00:00',1880.00,4,3,'2026-07-06 09:08:00','2026-07-06 10:25:00','2026-07-06 12:25:00','','2026-07-06 08:50:00','2026-07-06 12:25:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (15,'SO20260710001',15,13,3,6,'杭州市钱塘区学林街 8 号 3 幢 1101','2026-07-10 15:30:00',260.00,4,4,'2026-07-10 14:15:00','2026-07-10 15:38:00','2026-07-10 19:38:00','想在旁边送它最后一程。','2026-07-10 13:50:00','2026-07-10 19:38:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (16,'SO20260714001',16,8,2,4,'杭州市临平区南苑街道新城路 99 号','2026-07-14 09:20:00',680.00,4,2,'2026-07-14 09:05:00','2026-07-14 09:35:00','2026-07-14 12:35:00','','2026-07-14 08:40:00','2026-07-14 12:35:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (17,'SO20260719001',17,15,1,2,'杭州市滨江区江南大道 128 号 3 幢 1602','2026-07-19 11:00:00',3180.00,4,3,'2026-07-19 10:13:00','2026-07-19 11:08:00','2026-07-19 13:08:00','需要发票。','2026-07-19 10:05:00','2026-07-19 13:08:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (18,'SO20260724001',18,14,1,1,'杭州市西湖区文三路 88 号 2 单元 501','2026-07-24 16:10:00',1880.00,4,4,'2026-07-24 15:33:00','2026-07-24 16:25:00','2026-07-24 18:25:00','','2026-07-24 15:15:00','2026-07-24 18:25:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (19,'SO20260729001',19,8,1,1,'杭州市余杭区良渚文化村白鹭郡 12 幢','2026-07-29 10:40:00',1880.00,4,2,'2026-07-29 09:55:00','2026-07-29 11:05:00','2026-07-29 13:05:00','希望上门时轻一点，家里有老人，麻烦先打电话。','2026-07-29 09:30:00','2026-07-29 13:05:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (20,'SO20260803001',20,9,2,4,'杭州市拱墅区莫干山路 216 号 5 楼','2026-08-03 13:00:00',680.00,4,3,'2026-08-03 11:58:00','2026-08-03 13:15:00','2026-08-03 17:15:00','','2026-08-03 11:50:00','2026-08-03 17:15:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (21,'SO20260808001',21,10,1,3,'杭州市上城区清泰街 45 号 1 单元 702','2026-08-08 09:10:00',2380.00,4,4,'2026-08-08 07:52:00','2026-08-08 09:35:00','2026-08-08 11:35:00','遗物有一件小毯子要一起带走。','2026-08-08 07:40:00','2026-08-08 11:35:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (22,'SO20260813001',22,12,3,7,'杭州市萧山区市心北路 66 号 8 幢','2026-08-13 15:00:00',420.00,4,2,'2026-08-13 13:48:00','2026-08-13 15:00:00','2026-08-13 17:00:00','请尽量安排下午。','2026-08-13 13:30:00','2026-08-13 17:00:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (23,'SO20260818001',23,11,1,1,'杭州市钱塘区学林街 8 号 3 幢 1101','2026-08-18 10:30:00',1880.00,4,3,'2026-08-18 09:28:00','2026-08-18 10:45:00','2026-08-18 13:45:00','','2026-08-18 09:20:00','2026-08-18 13:45:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (24,'SO20260823001',24,8,2,4,'杭州市临平区南苑街道新城路 99 号','2026-08-23 14:40:00',680.00,4,4,'2026-08-23 13:53:00','2026-08-23 14:40:00','2026-08-23 17:40:00','想在旁边送它最后一程。','2026-08-23 13:45:00','2026-08-23 17:40:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (25,'SO20260828001',25,10,1,1,'杭州市滨江区江南大道 128 号 3 幢 1602','2026-08-28 09:00:00',1880.00,4,2,'2026-08-28 08:38:00','2026-08-28 09:08:00','2026-08-28 13:08:00','','2026-08-28 08:20:00','2026-08-28 13:08:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (26,'SO20260902001',26,14,1,2,'杭州市西湖区文三路 88 号 2 单元 501','2026-09-02 16:20:00',3180.00,4,3,'2026-09-02 15:08:00','2026-09-02 16:45:00','2026-09-02 19:45:00','需要发票。','2026-09-02 14:50:00','2026-09-02 19:45:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (27,'SO20260907001',27,13,2,4,'杭州市余杭区良渚文化村白鹭郡 12 幢','2026-09-07 10:10:00',680.00,4,4,'2026-09-07 09:05:00','2026-09-07 10:35:00','2026-09-07 13:35:00','','2026-09-07 08:40:00','2026-09-07 13:35:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (28,'SO20260912001',28,14,3,6,'杭州市拱墅区莫干山路 216 号 5 楼','2026-09-12 11:30:00',260.00,4,2,'2026-09-12 10:12:00','2026-09-12 11:30:00','2026-09-12 14:30:00','希望上门时轻一点，家里有老人，麻烦先打电话。','2026-09-12 10:00:00','2026-09-12 14:30:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (29,'SO20260917001',29,12,1,1,'杭州市上城区清泰街 45 号 1 单元 702','2026-09-17 14:00:00',1880.00,4,3,'2026-09-17 12:55:00','2026-09-17 14:08:00','2026-09-17 16:08:00','','2026-09-17 12:30:00','2026-09-17 16:08:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (30,'SO20260922001',30,15,1,3,'杭州市萧山区市心北路 66 号 8 幢','2026-09-22 09:40:00',2380.00,3,4,'2026-09-22 08:35:00','2026-09-22 09:48:00',NULL,'遗物有一件小毯子要一起带走。','2026-09-22 08:10:00','2026-09-22 11:48:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (31,'SO20260926001',31,8,2,4,'杭州市钱塘区学林街 8 号 3 幢 1101','2026-09-26 15:10:00',680.00,3,2,'2026-09-26 14:18:00','2026-09-26 15:18:00',NULL,'请尽量安排下午。','2026-09-26 14:00:00','2026-09-26 18:18:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (32,'SO20261002001',32,14,1,1,'杭州市临平区南苑街道新城路 99 号','2026-10-02 10:00:00',1880.00,3,3,'2026-10-02 08:42:00','2026-10-02 10:25:00',NULL,'','2026-10-02 08:30:00','2026-10-02 14:25:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (33,'SO20261006001',33,8,1,2,'杭州市滨江区江南大道 128 号 3 幢 1602','2026-10-06 13:20:00',3180.00,3,4,'2026-10-06 12:15:00','2026-10-06 13:45:00',NULL,'想在旁边送它最后一程。','2026-10-06 11:50:00','2026-10-06 16:45:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (34,'SO20261010001',34,15,1,1,'杭州市西湖区文三路 88 号 2 单元 501','2026-10-10 08:30:00',1880.00,3,2,'2026-10-10 07:02:00','2026-10-10 08:38:00',NULL,'','2026-10-10 06:50:00','2026-10-10 12:38:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (35,'SO20261014001',35,10,2,4,'杭州市余杭区良渚文化村白鹭郡 12 幢','2026-10-14 16:00:00',680.00,3,3,'2026-10-14 15:02:00','2026-10-14 16:00:00',NULL,'需要发票。','2026-10-14 14:50:00','2026-10-14 18:00:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (36,'SO20261018001',36,15,1,1,'杭州市拱墅区莫干山路 216 号 5 楼','2026-10-18 10:20:00',1880.00,3,4,'2026-10-18 09:02:00','2026-10-18 10:20:00',NULL,'','2026-10-18 08:50:00','2026-10-18 13:20:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (37,'SO20261021001',37,11,1,3,'杭州市上城区清泰街 45 号 1 单元 702','2026-10-21 14:30:00',2380.00,3,2,'2026-10-21 13:53:00','2026-10-21 14:30:00',NULL,'希望上门时轻一点，家里有老人，麻烦先打电话。','2026-10-21 13:35:00','2026-10-21 18:30:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (38,'SO20261024001',38,12,2,5,'杭州市萧山区市心北路 66 号 8 幢','2026-10-24 09:50:00',980.00,3,3,'2026-10-24 08:28:00','2026-10-24 10:15:00',NULL,'','2026-10-24 08:20:00','2026-10-24 12:15:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (39,'SO20261027001',39,9,1,1,'杭州市钱塘区学林街 8 号 3 幢 1101','2026-10-27 11:00:00',1880.00,2,4,'2026-10-27 10:32:00','2026-10-27 11:00:00',NULL,'遗物有一件小毯子要一起带走。','2026-10-27 10:20:00','2026-10-27 11:00:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (40,'SO20261028001',40,8,1,1,'杭州市临平区南苑街道新城路 99 号','2026-10-28 15:30:00',1880.00,2,2,'2026-10-28 14:02:00','2026-10-28 15:55:00',NULL,'请尽量安排下午。','2026-10-28 13:50:00','2026-10-28 15:55:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (41,'SO20261029001',41,13,2,4,'杭州市滨江区江南大道 128 号 3 幢 1602','2026-10-29 10:10:00',680.00,2,3,'2026-10-29 09:12:00','2026-10-29 10:35:00',NULL,'','2026-10-29 09:00:00','2026-10-29 10:35:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (42,'SO20261030001',42,9,3,6,'杭州市西湖区文三路 88 号 2 单元 501','2026-10-30 16:40:00',260.00,1,4,'2026-10-30 16:25:00',NULL,NULL,'想在旁边送它最后一程。','2026-10-30 16:00:00','2026-10-30 16:25:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (43,'SO20261101001',43,14,1,1,'杭州市余杭区良渚文化村白鹭郡 12 幢','2026-11-01 08:40:00',1880.00,0,NULL,NULL,NULL,NULL,'','2026-11-01 07:45:00','2026-11-01 07:45:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (44,'SO20261101002',44,9,1,2,'杭州市拱墅区莫干山路 216 号 5 楼','2026-11-01 11:20:00',3180.00,0,NULL,NULL,NULL,NULL,'需要发票。','2026-11-01 10:25:00','2026-11-01 10:25:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (45,'SO20261101003',45,11,2,4,'杭州市上城区清泰街 45 号 1 单元 702','2026-11-01 14:10:00',680.00,0,NULL,NULL,NULL,NULL,'','2026-11-01 13:00:00','2026-11-01 13:00:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (46,'SO20261101004',46,10,3,6,'杭州市萧山区市心北路 66 号 8 幢','2026-11-01 12:20:00',260.00,1,2,'2026-11-01 10:52:00',NULL,NULL,'希望上门时轻一点，家里有老人，麻烦先打电话。','2026-11-01 10:40:00','2026-11-01 10:52:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (47,'SO20261101005',47,12,1,1,'杭州市钱塘区学林街 8 号 3 幢 1101','2026-11-01 16:30:00',1880.00,0,NULL,NULL,NULL,NULL,'','2026-11-01 15:00:00','2026-11-01 15:00:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (48,'SO20261101006',48,11,1,2,'杭州市临平区南苑街道新城路 99 号','2026-11-01 07:00:00',3180.00,4,4,'2026-11-01 06:28:00','2026-11-01 07:00:00','2026-11-01 10:00:00','遗物有一件小毯子要一起带走。','2026-11-01 06:20:00','2026-11-01 10:00:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (49,'SO20261101007',49,9,1,1,'杭州市滨江区江南大道 128 号 3 幢 1602','2026-11-01 09:20:00',1880.00,0,NULL,NULL,NULL,NULL,'请尽量安排下午。','2026-11-01 08:40:00','2026-11-01 08:40:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (50,'SO20261101008',50,15,3,6,'杭州市西湖区文三路 88 号 2 单元 501','2026-11-01 10:30:00',260.00,1,3,'2026-11-01 09:02:00',NULL,NULL,'','2026-11-01 08:50:00','2026-11-01 09:02:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (51,'SO20261101009',51,13,2,4,'杭州市余杭区良渚文化村白鹭郡 12 幢','2026-11-01 13:00:00',680.00,2,4,'2026-11-01 11:32:00','2026-11-01 13:00:00',NULL,'想在旁边送它最后一程。','2026-11-01 11:20:00','2026-11-01 13:00:00');
INSERT INTO `service_order` (`id`,`order_no`,`pet_id`,`owner_id`,`service_type`,`item_id`,`pickup_address`,`appoint_time`,`amount`,`status`,`staff_id`,`accept_time`,`pickup_time`,`finish_time`,`remark`,`create_time`,`update_time`) VALUES (52,'SO20261101010',52,15,1,1,'杭州市拱墅区莫干山路 216 号 5 楼','2026-11-01 15:00:00',1880.00,0,NULL,NULL,NULL,NULL,'','2026-11-01 13:30:00','2026-11-01 13:30:00');

-- ---------------- 火化登记（对应 status>=3 的订单，单独火化均带过程视频） ----------------
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (1,1,6,'2026-05-02 11:20:00','2026-05-02 12:15:00','B-0001','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0001','2026-05-02 11:20:00','2026-05-02 12:15:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (2,2,7,'2026-05-04 15:35:00','2026-05-04 16:30:00','G2026050403',NULL,'1 号炉','集体火化批次，不提供骨灰','2026-05-04 15:35:00','2026-05-04 16:30:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (3,3,5,'2026-05-08 10:45:00','2026-05-08 11:55:00','B-0002','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0002','2026-05-08 10:45:00','2026-05-08 11:55:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (4,4,6,'2026-05-12 14:35:00','2026-05-12 15:30:00','B-0003',NULL,'1 号炉','骨灰已装盒，编号 B-0003','2026-05-12 14:35:00','2026-05-12 15:30:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (5,5,7,'2026-05-18 11:45:00','2026-05-18 13:20:00','B-0004','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0004','2026-05-18 11:45:00','2026-05-18 13:20:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (6,6,5,'2026-05-22 17:18:00','2026-05-22 18:43:00','G2026052207',NULL,'1 号炉','集体火化批次，不提供骨灰','2026-05-22 17:18:00','2026-05-22 18:43:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (7,7,6,'2026-06-03 11:05:00','2026-06-03 12:30:00','B-0005','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0005','2026-06-03 11:05:00','2026-06-03 12:30:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (8,8,7,'2026-06-07 14:20:00','2026-06-07 15:55:00','B-0006','/uploads/seed/video/cremation.mp4','1 号炉','骨灰已装盒，编号 B-0006','2026-06-07 14:20:00','2026-06-07 15:55:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (9,9,5,'2026-06-11 09:50:00','2026-06-11 11:15:00','G2026061101',NULL,'2 号炉','集体火化批次，不提供骨灰','2026-06-11 09:50:00','2026-06-11 11:15:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (10,10,6,'2026-06-15 18:38:00','2026-06-15 20:13:00','B-0007',NULL,'1 号炉','骨灰已装盒，编号 B-0007','2026-06-15 18:38:00','2026-06-15 20:13:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (11,11,7,'2026-06-21 11:05:00','2026-06-21 12:30:00','B-0008','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0008','2026-06-21 11:05:00','2026-06-21 12:30:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (12,12,5,'2026-06-26 09:25:00','2026-06-26 10:50:00','B-0009','/uploads/seed/video/cremation.mp4','1 号炉','骨灰已装盒，编号 B-0009','2026-06-26 09:25:00','2026-06-26 10:50:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (13,13,6,'2026-07-02 15:05:00','2026-07-02 16:30:00','G2026070205',NULL,'2 号炉','集体火化批次，不提供骨灰','2026-07-02 15:05:00','2026-07-02 16:30:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (14,14,7,'2026-07-06 11:00:00','2026-07-06 12:35:00','B-0010','/uploads/seed/video/cremation.mp4','1 号炉','骨灰已装盒，编号 B-0010','2026-07-06 11:00:00','2026-07-06 12:35:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (15,15,5,'2026-07-10 16:13:00','2026-07-10 17:38:00','B-0011',NULL,'2 号炉','骨灰已装盒，编号 B-0011','2026-07-10 16:13:00','2026-07-10 17:38:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (16,16,6,'2026-07-14 09:55:00','2026-07-14 11:20:00','G2026071408',NULL,'1 号炉','集体火化批次，不提供骨灰','2026-07-14 09:55:00','2026-07-14 11:20:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (17,17,7,'2026-07-19 11:28:00','2026-07-19 13:03:00','B-0012','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0012','2026-07-19 11:28:00','2026-07-19 13:03:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (18,18,5,'2026-07-24 17:15:00','2026-07-24 18:40:00','B-0013','/uploads/seed/video/cremation.mp4','1 号炉','骨灰已装盒，编号 B-0013','2026-07-24 17:15:00','2026-07-24 18:40:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (19,19,6,'2026-07-29 11:25:00','2026-07-29 12:50:00','B-0014','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0014','2026-07-29 11:25:00','2026-07-29 12:50:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (20,20,7,'2026-08-03 14:05:00','2026-08-03 15:15:00','G2026080303',NULL,'1 号炉','集体火化批次，不提供骨灰','2026-08-03 14:05:00','2026-08-03 15:15:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (21,21,5,'2026-08-08 10:10:00','2026-08-08 11:20:00','B-0015','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0015','2026-08-08 10:10:00','2026-08-08 11:20:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (22,22,6,'2026-08-13 15:35:00','2026-08-13 17:00:00','B-0016',NULL,'1 号炉','骨灰已装盒，编号 B-0016','2026-08-13 15:35:00','2026-08-13 17:00:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (23,23,7,'2026-08-18 11:35:00','2026-08-18 12:45:00','B-0017','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0017','2026-08-18 11:35:00','2026-08-18 12:45:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (24,24,5,'2026-08-23 15:15:00','2026-08-23 16:25:00','G2026082307',NULL,'1 号炉','集体火化批次，不提供骨灰','2026-08-23 15:15:00','2026-08-23 16:25:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (25,25,6,'2026-08-28 09:58:00','2026-08-28 11:33:00','B-0018','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0018','2026-08-28 09:58:00','2026-08-28 11:33:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (26,26,7,'2026-09-02 17:05:00','2026-09-02 18:30:00','B-0019','/uploads/seed/video/cremation.mp4','1 号炉','骨灰已装盒，编号 B-0019','2026-09-02 17:05:00','2026-09-02 18:30:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (27,27,5,'2026-09-07 11:25:00','2026-09-07 13:00:00','G2026090701',NULL,'2 号炉','集体火化批次，不提供骨灰','2026-09-07 11:25:00','2026-09-07 13:00:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (28,28,6,'2026-09-12 12:20:00','2026-09-12 13:30:00','B-0020',NULL,'1 号炉','骨灰已装盒，编号 B-0020','2026-09-12 12:20:00','2026-09-12 13:30:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (29,29,7,'2026-09-17 14:58:00','2026-09-17 15:53:00','B-0021','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0021','2026-09-17 14:58:00','2026-09-17 15:53:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (30,30,5,'2026-09-22 10:38:00','2026-09-22 12:03:00','B-0022','/uploads/seed/video/cremation.mp4','1 号炉','骨灰已装盒，编号 B-0022','2026-09-22 10:38:00','2026-09-22 12:03:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (31,31,6,'2026-09-26 15:38:00','2026-09-26 16:48:00','G2026092605',NULL,'2 号炉','集体火化批次，不提供骨灰','2026-09-26 15:38:00','2026-09-26 16:48:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (32,32,7,'2026-10-02 11:15:00','2026-10-02 12:10:00','B-0023','/uploads/seed/video/cremation.mp4','1 号炉','骨灰已装盒，编号 B-0023','2026-10-02 11:15:00','2026-10-02 12:10:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (33,33,5,'2026-10-06 14:05:00','2026-10-06 15:00:00','B-0024','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0024','2026-10-06 14:05:00','2026-10-06 15:00:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (34,34,6,'2026-10-10 09:13:00','2026-10-10 10:08:00','B-0025','/uploads/seed/video/cremation.mp4','1 号炉','骨灰已装盒，编号 B-0025','2026-10-10 09:13:00','2026-10-10 10:08:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (35,35,7,'2026-10-14 16:20:00','2026-10-14 17:15:00','G2026101409',NULL,'2 号炉','集体火化批次，不提供骨灰','2026-10-14 16:20:00','2026-10-14 17:15:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (36,36,5,'2026-10-18 11:10:00','2026-10-18 12:35:00','B-0026','/uploads/seed/video/cremation.mp4','1 号炉','骨灰已装盒，编号 B-0026','2026-10-18 11:10:00','2026-10-18 12:35:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (37,37,6,'2026-10-21 14:50:00','2026-10-21 16:00:00','B-0027','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0027','2026-10-21 14:50:00','2026-10-21 16:00:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (38,38,7,'2026-10-24 11:05:00','2026-10-24 12:15:00','G2026102403',NULL,'1 号炉','集体火化批次，不提供骨灰','2026-10-24 11:05:00','2026-10-24 12:15:00');
INSERT INTO `cremation` (`id`,`order_id`,`cremator_id`,`start_time`,`end_time`,`ash_no`,`video_url`,`furnace_no`,`remark`,`create_time`,`update_time`) VALUES (39,48,5,'2026-11-01 07:35:00','2026-11-01 09:00:00','B-0028','/uploads/seed/video/cremation.mp4','2 号炉','骨灰已装盒，编号 B-0028','2026-11-01 07:35:00','2026-11-01 09:00:00');

-- ---------------- 骨灰寄存（含 30 天内到期、已逾期、已取走三类样本） ----------------
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (1,'S00001',1,'A-01-01','2026-05-02','2026-11-05',480.00,1,0,'','2026-05-02 12:15:00','2026-05-02 12:15:00');
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (2,'S00002',3,'A-01-02','2026-05-08','2026-11-18',960.00,1,0,'','2026-05-08 11:55:00','2026-05-08 11:55:00');
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (3,'S00003',4,'A-01-03','2026-05-12','2026-11-27',960.00,1,0,'','2026-05-12 15:30:00','2026-05-12 15:30:00');
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (4,'S00004',5,'A-01-04','2026-05-18','2026-12-26',480.00,1,0,'','2026-05-18 13:20:00','2026-05-18 13:20:00');
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (5,'S00005',7,'A-02-01','2026-06-03','2027-01-20',960.00,1,0,'','2026-06-03 12:30:00','2026-06-03 12:30:00');
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (6,'S00006',8,'A-02-02','2026-06-07','2027-03-01',960.00,1,0,'','2026-06-07 15:55:00','2026-06-07 15:55:00');
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (7,'S00007',10,'A-02-03','2026-06-15','2027-05-20',480.00,1,0,'','2026-06-15 20:13:00','2026-06-15 20:13:00');
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (8,'S00008',11,'A-02-04','2026-06-21','2026-11-19',960.00,2,0,'已取走，骨灰由宠主领回','2026-06-21 12:30:00','2026-06-21 12:30:00');
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (9,'S00009',12,'A-03-01','2026-06-26','2027-07-19',960.00,1,0,'','2026-06-26 10:50:00','2026-06-26 10:50:00');
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (10,'S00010',14,'A-03-02','2026-07-06','2026-11-10',480.00,1,0,'','2026-07-06 12:35:00','2026-07-06 12:35:00');
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (11,'S00011',15,'A-03-03','2026-07-10','2027-08-28',960.00,1,0,'','2026-07-10 17:38:00','2026-07-10 17:38:00');
INSERT INTO `ash_storage` (`id`,`storage_no`,`cremation_id`,`position`,`start_date`,`expire_date`,`fee`,`status`,`remind_count`,`remark`,`create_time`,`update_time`) VALUES (12,'S00012',17,'A-03-04','2026-07-19','2026-12-16',960.00,2,0,'已取走，骨灰由宠主领回','2026-07-19 13:03:00','2026-07-19 13:03:00');

-- ---------------- 纪念页（10 个，8 公开 2 私密） ----------------
INSERT INTO `memorial` (`id`,`pet_id`,`owner_id`,`title`,`photos`,`message`,`anniversary_remind`,`visibility`,`view_count`,`create_time`,`update_time`) VALUES (1,1,9,'豆豆 的纪念页','/uploads/seed/pet/08.jpg,/uploads/seed/memorial/01.jpg,/uploads/seed/memorial/02.jpg,/uploads/seed/memorial/03.jpg','你总在门口等我回家，听见钥匙声就开始摇尾巴。这十三年你陪我从租房到有了自己的家，这次换我送你，慢慢走。',1,1,421,'2026-06-05 11:00:00','2026-10-20 09:00:00');
INSERT INTO `memorial` (`id`,`pet_id`,`owner_id`,`title`,`photos`,`message`,`anniversary_remind`,`visibility`,`view_count`,`create_time`,`update_time`) VALUES (2,3,10,'可乐 的纪念页','/uploads/seed/pet/03.jpg,/uploads/seed/memorial/04.jpg,/uploads/seed/memorial/05.jpg,/uploads/seed/memorial/06.jpg','沙发那个凹陷还在，你只是去晒太阳了。碗里的水我每天还是照换。',1,1,268,'2026-06-17 11:00:00','2026-10-20 09:00:00');
INSERT INTO `memorial` (`id`,`pet_id`,`owner_id`,`title`,`photos`,`message`,`anniversary_remind`,`visibility`,`view_count`,`create_time`,`update_time`) VALUES (3,4,10,'花卷 的纪念页','/uploads/seed/pet/04.jpg,/uploads/seed/memorial/01.jpg,/uploads/seed/memorial/02.jpg,/uploads/seed/memorial/03.jpg','十五年了，谢谢你一直都在。最后那晚你靠在我腿上，我知道你在跟我道别。',1,1,902,'2026-06-29 11:00:00','2026-10-20 09:00:00');
INSERT INTO `memorial` (`id`,`pet_id`,`owner_id`,`title`,`photos`,`message`,`anniversary_remind`,`visibility`,`view_count`,`create_time`,`update_time`) VALUES (4,5,8,'年糕 的纪念页','/uploads/seed/pet/06.jpg,/uploads/seed/memorial/04.jpg,/uploads/seed/memorial/05.jpg,/uploads/seed/memorial/06.jpg','你最喜欢趴在窗台看鸟，现在窗台空了，我把你的小窝留在原位。',1,1,176,'2026-07-11 11:00:00','2026-10-20 09:00:00');
INSERT INTO `memorial` (`id`,`pet_id`,`owner_id`,`title`,`photos`,`message`,`anniversary_remind`,`visibility`,`view_count`,`create_time`,`update_time`) VALUES (5,6,9,'团子 的纪念页','/uploads/seed/pet/01.jpg,/uploads/seed/memorial/01.jpg,/uploads/seed/memorial/02.jpg,/uploads/seed/memorial/03.jpg','每次下雨你都怕，会钻进我被子里。今年第一场雨，我替你留了半边床。',1,1,88,'2026-07-23 11:00:00','2026-10-20 09:00:00');
INSERT INTO `memorial` (`id`,`pet_id`,`owner_id`,`title`,`photos`,`message`,`anniversary_remind`,`visibility`,`view_count`,`create_time`,`update_time`) VALUES (6,8,11,'咪咪 的纪念页','/uploads/seed/pet/02.jpg,/uploads/seed/memorial/04.jpg,/uploads/seed/memorial/05.jpg,/uploads/seed/memorial/06.jpg','你走的那天很安静，像睡着一样。我把你的毛做成了一枚吊坠，戴着它出门。',1,1,512,'2026-08-04 11:00:00','2026-10-20 09:00:00');
INSERT INTO `memorial` (`id`,`pet_id`,`owner_id`,`title`,`photos`,`message`,`anniversary_remind`,`visibility`,`view_count`,`create_time`,`update_time`) VALUES (7,10,10,'旺财 的纪念页','/uploads/seed/pet/05.jpg,/uploads/seed/memorial/01.jpg,/uploads/seed/memorial/02.jpg,/uploads/seed/memorial/03.jpg','谢谢你陪我等过最难的那两年。以后我结婚，会给你留一个位置。',1,1,143,'2026-08-16 11:00:00','2026-10-20 09:00:00');
INSERT INTO `memorial` (`id`,`pet_id`,`owner_id`,`title`,`photos`,`message`,`anniversary_remind`,`visibility`,`view_count`,`create_time`,`update_time`) VALUES (8,16,8,'元宝 的纪念页','/uploads/seed/pet/07.jpg,/uploads/seed/memorial/04.jpg,/uploads/seed/memorial/05.jpg,/uploads/seed/memorial/06.jpg','你爱吃西瓜，夏天我总偷偷喂你。今年夏天，我买了半个，一个人吃不完了。',1,1,61,'2026-08-28 11:00:00','2026-10-20 09:00:00');
INSERT INTO `memorial` (`id`,`pet_id`,`owner_id`,`title`,`photos`,`message`,`anniversary_remind`,`visibility`,`view_count`,`create_time`,`update_time`) VALUES (9,19,8,'球球 的纪念页','/uploads/seed/pet/08.jpg,/uploads/seed/memorial/01.jpg,/uploads/seed/memorial/02.jpg,/uploads/seed/memorial/03.jpg','你总是抢我的拖鞋，我骂过你很多次。现在拖鞋还在门口，我不舍得收。',0,0,307,'2026-09-09 11:00:00','2026-10-20 09:00:00');
INSERT INTO `memorial` (`id`,`pet_id`,`owner_id`,`title`,`photos`,`message`,`anniversary_remind`,`visibility`,`view_count`,`create_time`,`update_time`) VALUES (10,24,8,'皮蛋 的纪念页','/uploads/seed/pet/01.jpg,/uploads/seed/memorial/04.jpg,/uploads/seed/memorial/05.jpg,/uploads/seed/memorial/06.jpg','十二年的清晨都是你叫我起床。现在我定闹钟，但总在响之前醒。',0,0,45,'2026-09-21 11:00:00','2026-10-20 09:00:00');

-- ---------------- 纪念品（8 件） ----------------
INSERT INTO `memorial_goods` (`id`,`name`,`category`,`price`,`cover`,`description`,`stock`,`sales`,`status`,`create_time`,`update_time`) VALUES (1,'骨灰纪念吊坠 · 925 银','骨灰饰品',680.00,'/uploads/seed/goods/01.jpg','可旋开小仓，内置少量骨灰，配 45cm 银链',60,34,1,'2026-06-10 10:00:00','2026-10-15 10:00:00');
INSERT INTO `memorial_goods` (`id`,`name`,`category`,`price`,`cover`,`description`,`stock`,`sales`,`status`,`create_time`,`update_time`) VALUES (2,'骨灰琉璃珠手串','骨灰饰品',880.00,'/uploads/seed/goods/02.jpg','骨灰融入琉璃，手工吹制，每颗纹理不同',28,19,1,'2026-06-15 10:00:00','2026-10-15 10:00:00');
INSERT INTO `memorial_goods` (`id`,`name`,`category`,`price`,`cover`,`description`,`stock`,`sales`,`status`,`create_time`,`update_time`) VALUES (3,'爪印纪念框 · 木质','爪印定制',320.00,'/uploads/seed/goods/03.jpg','现场取爪印，石膏成型后装框，附姓名刻字',45,62,1,'2026-06-20 10:00:00','2026-10-15 10:00:00');
INSERT INTO `memorial_goods` (`id`,`name`,`category`,`price`,`cover`,`description`,`stock`,`sales`,`status`,`create_time`,`update_time`) VALUES (4,'毛发纪念瓶','毛发纪念',260.00,'/uploads/seed/goods/04.jpg','取一撮毛发封入玻璃瓶，配木质底座',80,41,1,'2026-06-25 10:00:00','2026-10-15 10:00:00');
INSERT INTO `memorial_goods` (`id`,`name`,`category`,`price`,`cover`,`description`,`stock`,`sales`,`status`,`create_time`,`update_time`) VALUES (5,'纪念相框 · 六格','纪念相框',198.00,'/uploads/seed/goods/05.jpg','实木六格相框，可放 6 张照片，含刻字牌',120,88,1,'2026-06-30 10:00:00','2026-10-15 10:00:00');
INSERT INTO `memorial_goods` (`id`,`name`,`category`,`price`,`cover`,`description`,`stock`,`sales`,`status`,`create_time`,`update_time`) VALUES (6,'骨灰纪念戒','骨灰饰品',1280.00,'/uploads/seed/goods/06.jpg','戒圈内嵌骨灰仓，钛钢材质，可日常佩戴',15,7,1,'2026-07-05 10:00:00','2026-10-15 10:00:00');
INSERT INTO `memorial_goods` (`id`,`name`,`category`,`price`,`cover`,`description`,`stock`,`sales`,`status`,`create_time`,`update_time`) VALUES (7,'爪印钥匙扣','爪印定制',128.00,'/uploads/seed/goods/03.jpg','爪印缩印于亚克力，双面保护',200,156,1,'2026-07-10 10:00:00','2026-10-15 10:00:00');
INSERT INTO `memorial_goods` (`id`,`name`,`category`,`price`,`cover`,`description`,`stock`,`sales`,`status`,`create_time`,`update_time`) VALUES (8,'纪念册 · 精装','纪念相框',380.00,'/uploads/seed/goods/05.jpg','40 页精装相册，含时间轴与寄语排版',50,23,1,'2026-07-15 10:00:00','2026-10-15 10:00:00');

-- ---------------- 纪念品定制订单（9 单） ----------------
INSERT INTO `goods_order` (`id`,`order_no`,`goods_id`,`owner_id`,`pet_id`,`quantity`,`amount`,`status`,`remark`,`create_time`,`update_time`) VALUES (1,'GO20260605142001',1,9,1,1,680.00,3,'刻字：豆豆','2026-06-05 14:20:00','2026-06-05 14:20:00');
INSERT INTO `goods_order` (`id`,`order_no`,`goods_id`,`owner_id`,`pet_id`,`quantity`,`amount`,`status`,`remark`,`create_time`,`update_time`) VALUES (2,'GO20260618142002',3,10,3,2,640.00,2,'','2026-06-18 14:20:00','2026-06-18 14:20:00');
INSERT INTO `goods_order` (`id`,`order_no`,`goods_id`,`owner_id`,`pet_id`,`quantity`,`amount`,`status`,`remark`,`create_time`,`update_time`) VALUES (3,'GO20260702142003',2,11,2,1,880.00,1,'刻字：黑豆','2026-07-02 14:20:00','2026-07-02 14:20:00');
INSERT INTO `goods_order` (`id`,`order_no`,`goods_id`,`owner_id`,`pet_id`,`quantity`,`amount`,`status`,`remark`,`create_time`,`update_time`) VALUES (4,'GO20260714142004',5,8,5,1,198.00,3,'','2026-07-14 14:20:00','2026-07-14 14:20:00');
INSERT INTO `goods_order` (`id`,`order_no`,`goods_id`,`owner_id`,`pet_id`,`quantity`,`amount`,`status`,`remark`,`create_time`,`update_time`) VALUES (5,'GO20260821142005',4,11,7,2,520.00,0,'刻字：大壮','2026-08-21 14:20:00','2026-08-21 14:20:00');
INSERT INTO `goods_order` (`id`,`order_no`,`goods_id`,`owner_id`,`pet_id`,`quantity`,`amount`,`status`,`remark`,`create_time`,`update_time`) VALUES (6,'GO20260909142006',6,10,4,1,1280.00,2,'','2026-09-09 14:20:00','2026-09-09 14:20:00');
INSERT INTO `goods_order` (`id`,`order_no`,`goods_id`,`owner_id`,`pet_id`,`quantity`,`amount`,`status`,`remark`,`create_time`,`update_time`) VALUES (7,'GO20260917142007',7,9,6,1,128.00,1,'刻字：团子','2026-09-17 14:20:00','2026-09-17 14:20:00');
INSERT INTO `goods_order` (`id`,`order_no`,`goods_id`,`owner_id`,`pet_id`,`quantity`,`amount`,`status`,`remark`,`create_time`,`update_time`) VALUES (8,'GO20261006142008',8,11,8,3,1140.00,0,'','2026-10-06 14:20:00','2026-10-06 14:20:00');
INSERT INTO `goods_order` (`id`,`order_no`,`goods_id`,`owner_id`,`pet_id`,`quantity`,`amount`,`status`,`remark`,`create_time`,`update_time`) VALUES (9,'GO20261016142009',1,10,10,1,680.00,2,'刻字：旺财','2026-10-16 14:20:00','2026-10-16 14:20:00');

-- ---------------- 提醒记录（寄存到期 / 生日 / 忌日） ----------------
INSERT INTO `remind_log` (`id`,`remind_type`,`target_id`,`target_name`,`owner_id`,`remind_date`,`content`,`channel`,`status`,`create_time`) VALUES (1,3,1,'豆豆',8,'2026-10-28','寄存位 A-01-01 的豆豆将于 2026-11-05 到期（剩余 4 天），请提醒宠主续费','站内',1,'2026-10-28 00:00:00');
INSERT INTO `remind_log` (`id`,`remind_type`,`target_id`,`target_name`,`owner_id`,`remind_date`,`content`,`channel`,`status`,`create_time`) VALUES (2,3,2,'花卷',9,'2026-10-29','寄存位 A-01-02 的骨灰将于 2026-11-18 到期（剩余 17 天），请提醒宠主续费','站内',1,'2026-10-29 00:00:00');
INSERT INTO `remind_log` (`id`,`remind_type`,`target_id`,`target_name`,`owner_id`,`remind_date`,`content`,`channel`,`status`,`create_time`) VALUES (3,3,3,'阿黄',10,'2026-10-30','寄存位 A-01-03 的骨灰将于 2026-11-27 到期（剩余 26 天），请提醒宠主续费','站内',1,'2026-10-30 00:00:00');
INSERT INTO `remind_log` (`id`,`remind_type`,`target_id`,`target_name`,`owner_id`,`remind_date`,`content`,`channel`,`status`,`create_time`) VALUES (4,1,1,'豆豆',11,'2026-10-31','今天是豆豆的生日，如果它还在，今年 13 岁','站内',1,'2026-10-31 00:00:00');
INSERT INTO `remind_log` (`id`,`remind_type`,`target_id`,`target_name`,`owner_id`,`remind_date`,`content`,`channel`,`status`,`create_time`) VALUES (5,2,2,'花卷',12,'2026-11-01','今天是花卷离开的第 0 年，纪念页还在等你','站内',1,'2026-11-01 00:00:00');
INSERT INTO `remind_log` (`id`,`remind_type`,`target_id`,`target_name`,`owner_id`,`remind_date`,`content`,`channel`,`status`,`create_time`) VALUES (6,1,4,'团子',13,'2026-11-02','今天是团子的生日，如果它还在，今年 10 岁','站内',1,'2026-11-02 00:00:00');
INSERT INTO `remind_log` (`id`,`remind_type`,`target_id`,`target_name`,`owner_id`,`remind_date`,`content`,`channel`,`status`,`create_time`) VALUES (7,3,5,'年糕',14,'2026-11-03','寄存位 A-02-01 的骨灰已逾期 95 天，可启动无主处理流程（第 1 次通知）','站内',0,'2026-11-03 00:00:00');
INSERT INTO `remind_log` (`id`,`remind_type`,`target_id`,`target_name`,`owner_id`,`remind_date`,`content`,`channel`,`status`,`create_time`) VALUES (8,1,6,'雪球',15,'2026-11-04','今天是雪球的生日，如果它还在，今年 11 岁','站内',0,'2026-11-04 00:00:00');
INSERT INTO `remind_log` (`id`,`remind_type`,`target_id`,`target_name`,`owner_id`,`remind_date`,`content`,`channel`,`status`,`create_time`) VALUES (9,2,9,'布丁',8,'2026-11-05','今天是布丁离开的第 1 年，纪念页还在等你','站内',0,'2026-11-05 00:00:00');
INSERT INTO `remind_log` (`id`,`remind_type`,`target_id`,`target_name`,`owner_id`,`remind_date`,`content`,`channel`,`status`,`create_time`) VALUES (10,3,4,'可乐',9,'2026-11-06','寄存位 A-01-04 的骨灰已逾期 12 天，请尽快联系宠主','站内',0,'2026-11-06 00:00:00');

-- ---------------- 公告 ----------------
INSERT INTO `sys_notice` (`id`,`title`,`content`,`target_role`,`publish_status`,`publish_at`,`create_by`,`create_time`) VALUES (1,'关于 2026 年冬季服务时间调整的通知','自 2026 年 11 月 15 日起，上门接送服务时间调整为 07:00—22:00，火化中心 24 小时值班。夜间（22:00—次日 07:00）接送需加收 120 元夜间服务费，下单时页面会明确提示。',NULL,1,'2026-10-28 09:00:00',1,'2026-09-10 09:00:00');
INSERT INTO `sys_notice` (`id`,`title`,`content`,`target_role`,`publish_status`,`publish_at`,`create_by`,`create_time`) VALUES (2,'单独火化过程视频查看方式说明','单独火化订单完成后，过程视频会在 24 小时内上传到订单详情页，宠主可随时回看与下载。视频保存期为 12 个月，到期前 30 天会提醒备份。','owner',1,'2026-10-20 10:30:00',1,'2026-09-14 09:00:00');
INSERT INTO `sys_notice` (`id`,`title`,`content`,`target_role`,`publish_status`,`publish_at`,`create_by`,`create_time`) VALUES (3,'寄存到期与续费规则','骨灰寄存到期前 30 天，我们会通过站内提醒与短信通知续费。到期未续费超过 90 天，将按无主骨灰处理，处理前会进行两次书面通知。',NULL,1,'2026-10-12 14:00:00',1,'2026-09-18 09:00:00');
INSERT INTO `sys_notice` (`id`,`title`,`content`,`target_role`,`publish_status`,`publish_at`,`create_by`,`create_time`) VALUES (4,'新增「爪印纪念框」现场取模服务','即日起，所有单独火化订单可现场免费取爪印一次，石膏成型后可选装框（¥320 起）。需要保留爪印请在预约备注中说明。','owner',1,'2026-09-26 11:20:00',1,'2026-09-22 09:00:00');
INSERT INTO `sys_notice` (`id`,`title`,`content`,`target_role`,`publish_status`,`publish_at`,`create_by`,`create_time`) VALUES (5,'服务专员接单响应考核办法（内部）','接单响应时间纳入月度考核：30 分钟内响应为达标，超过 45 分钟计一次异常。连续两月异常将调整派单权重。','staff',1,'2026-09-18 16:40:00',1,'2026-09-26 09:00:00');
INSERT INTO `sys_notice` (`id`,`title`,`content`,`target_role`,`publish_status`,`publish_at`,`create_by`,`create_time`) VALUES (6,'火化设备年度检修安排（草稿）','1 号炉计划于 12 月 5 日—12 月 7 日检修，期间单独火化统一安排至 2 号炉，请提前与调度确认排期。','cremator',0,NULL,1,'2026-09-30 09:00:00');

-- ---------------- 操作日志（近期写操作样本） ----------------
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (1,1,'周敏','服务定价','修改服务项目','/api/service-item/2','PUT','[]','127.0.0.1',12,'2026-10-25 09:30:00');
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (2,2,'赵一鸣','服务订单','专员接单','/api/order/41/accept','PUT','[]','127.0.0.1',13,'2026-10-25 16:30:00');
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (3,2,'赵一鸣','服务订单','接送登记','/api/order/40/pickup','PUT','[]','127.0.0.1',14,'2026-10-25 23:30:00');
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (4,5,'李国强','火化登记','新增火化登记','/api/cremation','POST','[]','127.0.0.1',15,'2026-10-26 06:30:00');
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (5,5,'李国强','火化登记','上传过程视频','/api/cremation/36/video','PUT','[]','127.0.0.1',16,'2026-10-26 13:30:00');
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (6,1,'周敏','骨灰寄存','办理寄存','/api/storage','POST','[]','127.0.0.1',17,'2026-10-26 20:30:00');
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (7,3,'孙晓宇','骨灰寄存','寄存续费','/api/storage/8/renew','PUT','[]','127.0.0.1',18,'2026-10-27 03:30:00');
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (8,1,'周敏','纪念品','修改纪念品','/api/goods/3','PUT','[]','127.0.0.1',19,'2026-10-27 10:30:00');
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (9,1,'周敏','公告管理','新增公告','/api/notice','POST','[]','127.0.0.1',20,'2026-10-27 17:30:00');
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (10,1,'周敏','角色管理','分配菜单','/api/role/2/menus','PUT','[]','127.0.0.1',21,'2026-10-28 00:30:00');
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (11,1,'周敏','提醒管理','手动扫描提醒','/api/remind/scan','POST','[]','127.0.0.1',22,'2026-10-28 07:30:00');
INSERT INTO `sys_operation_log` (`id`,`operator_id`,`operator_name`,`module`,`action`,`request_uri`,`request_method`,`params`,`ip`,`cost_ms`,`create_time`) VALUES (12,2,'赵一鸣','服务订单','专员接单','/api/order/43/accept','PUT','[]','127.0.0.1',23,'2026-10-28 14:30:00');

-- ------------------------------------------------------------
-- 待接单订单的预约时间按「导入时刻」顺延，避免演示时整池全部显示超时
-- id 43 保留一单已超时（用于展示红色告警态），其余按 40 分钟~5 小时排布
-- ------------------------------------------------------------
UPDATE `service_order` SET `create_time` = DATE_SUB(NOW(), INTERVAL 52 MINUTE),
       `appoint_time` = DATE_SUB(NOW(), INTERVAL 15 MINUTE) WHERE `id` = 43;
UPDATE `service_order` SET `create_time` = DATE_SUB(NOW(), INTERVAL 6 MINUTE),
       `appoint_time` = DATE_ADD(NOW(), INTERVAL 45 MINUTE) WHERE `id` = 44;
UPDATE `service_order` SET `create_time` = DATE_SUB(NOW(), INTERVAL 11 MINUTE),
       `appoint_time` = DATE_ADD(NOW(), INTERVAL 95 MINUTE) WHERE `id` = 45;
UPDATE `service_order` SET `create_time` = DATE_SUB(NOW(), INTERVAL 16 MINUTE),
       `appoint_time` = DATE_ADD(NOW(), INTERVAL 170 MINUTE) WHERE `id` = 47;
UPDATE `service_order` SET `create_time` = DATE_SUB(NOW(), INTERVAL 21 MINUTE),
       `appoint_time` = DATE_ADD(NOW(), INTERVAL 215 MINUTE) WHERE `id` = 49;
UPDATE `service_order` SET `create_time` = DATE_SUB(NOW(), INTERVAL 26 MINUTE),
       `appoint_time` = DATE_ADD(NOW(), INTERVAL 300 MINUTE) WHERE `id` = 52;

-- ============================================================
-- 数据核对
-- ============================================================
