package com.pet.funeral.config;

import java.lang.annotation.*;

/** 后台写操作审计注解 */
@Target(ElementType.METHOD)
@Retention(RetentionPolicy.RUNTIME)
@Documented
public @interface OpLog {
    String module();
    String action();
}
