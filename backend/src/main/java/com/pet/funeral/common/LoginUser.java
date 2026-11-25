package com.pet.funeral.common;

import java.io.Serializable;

/**
 * 登录态（从 JWT 解析）
 *
 * 令牌只放身份必要的 id/账号/姓名/角色，业务数据每次从库里取，
 * 避免令牌有效期内（24 小时）数据陈旧。
 */
public class LoginUser implements Serializable {
    private Long id;
    private String username;
    private String realName;
    /** admin 机构管理员 / teacher 带队老师 / parent 家长 */
    private String roleCode;
    /** 所属机构名称（机构管理员与带队老师有值） */
    private String orgName;
    /** 岗位 */
    private String title;

    public LoginUser() {}

    public LoginUser(Long id, String username, String realName, String roleCode, String orgName, String title) {
        this.id = id;
        this.username = username;
        this.realName = realName;
        this.roleCode = roleCode;
        this.orgName = orgName;
        this.title = title;
    }

    public Long getId() { return id; }
    public String getUsername() { return username; }
    public String getRealName() { return realName; }
    public String getRoleCode() { return roleCode; }
    public String getOrgName() { return orgName; }
    public String getTitle() { return title; }
}
