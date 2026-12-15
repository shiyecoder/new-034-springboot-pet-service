# 基于SpringBoot+Vue的宠物殡葬与纪念服务管理系统

**项目编号** `NEW-034`  
**技术栈** Spring Boot / Vue / MySQL

需要源码、SQL 或配套资料，请通过[领取说明](https://github.com/shiyecoder/project-showcase/blob/main/GET-PROJECT.md)里的微信或抖音联系，发送「领取项目 NEW-034，基于SpringBoot+Vue的宠物殡葬与纪念服务管理系统」。具体材料以回复为准。

## 项目简介

提供预约、上门接送、单独/集体火化、骨灰寄存与纪念品定制，全程节点可查，生成专属纪念页面（照片、寄语、纪念日提醒）。

**宠物离世时主人情绪脆弱，服务流程却不透明**　接送多久到、火化是否单独、骨灰怎么寄存，沟通全靠电话，事后也没有纪念载体。

#### 适用角色

- **宠主**　预约、选择服务、查看流程、留下纪念寄语。
- **服务专员**　接单、上门接送、现场沟通。
- **火化师**　火化登记、骨灰装盒、编号。
- **管理员**　服务定价、纪念品、寄存管理。

#### 核心功能

**预约与接送**

- **在线预约**　选服务类型、时间、地址。
- **接送登记**　核对宠物信息与遗物。

**火化与骨灰**

- **火化登记**　开始结束时间、骨灰编号。
- **过程视频**　单独火化全程录制。

- **纪念日提醒**　生日与离世日推送。

#### 业务流程与规则

**核心业务流程**

宠主在线预约，选择服务类型与时间。专员上门接送，核对宠物信息与遗物。按约定方式火化（单独/集体），全程可视频。骨灰装盒编号，可现场领取或寄存。生成纪念页，上传照片与寄语。纪念日、生日自动提醒，寄存到期提醒续费。

**关键业务规则**

单独火化必须上传过程视频，集体火化不提供骨灰。骨灰编号唯一，与火化记录一一对应。寄存到期前 30 天提醒，逾期 90 天按无主处理（需两次通知）。纪念页默认公开可访问，宠主可设为私密。

#### 系统设计

- **分层约定**　Controller 只做参数校验与协议转换，业务规则全部落在 Service，Mapper 只负责数据访问。跨表事务在 Service 层用 @Transactional 声明，禁止在 Controller 中开启事务。

#### 业务数据

- **宠物档案**　相关记录包括宠物名、种类、品种、生日、离世日期、体重 kg、照片。
- **服务订单**　相关记录包括订单号、宠物、宠主、单独火化、集体火化、仅接送、接送地址、预约时间、金额。
- **火化登记**　相关记录包括订单、火化师、开始、结束、骨灰编号、过程视频。
- **骨灰寄存**　相关记录包括火化记录、寄存位、开始、到期、费用、寄存中、已取走、已到期。
- **纪念页**　相关记录包括宠物、照片、主人寄语、是否提醒、访问量。

#### 技术栈与数据关联

案例采用 Spring Boot、MyBatis-Plus、Vue 3、Element Plus 和 MySQL。前端按角色提供操作页面、详情和查询入口，后端集中处理数据校验和业务状态，数据库保存流程各阶段产生的记录。阅读项目时可以先用宠物档案、服务订单、火化登记定位核心数据，再对照页面操作前后的记录变化。查看业务页面时，可以把当前状态、提交人和处理结果放在一起核对。同一条记录从办理页面进入汇总查询之后，可以继续按对应业务条件回查详情，便于解释统计结果来自哪些操作。

## 界面截图

[![项目界面 1](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/01.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/01.jpg)
[![项目界面 2](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/02.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/02.jpg)

[![项目界面 3](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/03.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/03.jpg)
[![项目界面 4](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/04.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/04.jpg)

[![项目界面 5](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/05.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/05.jpg)
[![项目界面 6](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/06.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/06.jpg)

[![项目界面 7](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/07.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/07.jpg)
[![项目界面 8](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/08.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/08.jpg)

[![项目界面 9](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/09.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/09.jpg)
[![项目界面 10](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/10.jpg)](https://raw.githubusercontent.com/shiyecoder/project-showcase/5ad9983a76d435fe94f93edc072fbd6611e673f4/assets/project-details/new-034/10.jpg)

### 功能要点

- 预约与接送

- 火化与骨灰

- 纪念服务

### 演示视频

原项目包含演示视频。联系时发送「领取项目 NEW-034」，可一并询问对应视频。

[返回项目总目录](https://github.com/shiyecoder/project-showcase)
