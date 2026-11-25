package com.pet.funeral.common;

/**
 * 当前请求的登录用户上下文（ThreadLocal）
 *
 * 角色口径与需求文档一致：
 * admin 管理员 / staff 服务专员 / cremator 火化师 / owner 宠主
 */
public class UserContext {
    private static final ThreadLocal<LoginUser> HOLDER = new ThreadLocal<>();

    public static void set(LoginUser u) { HOLDER.set(u); }
    public static LoginUser get() { return HOLDER.get(); }
    public static Long id() { LoginUser u = HOLDER.get(); return u == null ? null : u.getId(); }
    public static String role() { LoginUser u = HOLDER.get(); return u == null ? null : u.getRoleCode(); }
    public static void clear() { HOLDER.remove(); }

    /** 角色校验，不匹配抛 403 */
    public static void requireRole(String... roles) {
        String r = role();
        for (String x : roles) if (x.equals(r)) return;
        throw new BizException(403, "无权访问该资源");
    }

    public static boolean isAdmin() { return "admin".equals(role()); }
    public static boolean isStaff() { return "staff".equals(role()); }
    public static boolean isCremator() { return "cremator".equals(role()); }
    public static boolean isOwner() { return "owner".equals(role()); }

    /** 后台三种岗位（管理员/专员/火化师）走管理端布局 */
    public static boolean isBackOffice() {
        return isAdmin() || isStaff() || isCremator();
    }
}
