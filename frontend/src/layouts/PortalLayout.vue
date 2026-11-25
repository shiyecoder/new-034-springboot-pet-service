<template>
  <div class="portal">
    <header class="pnav">
      <div class="brand">
        <div class="logo"><Icon name="paw" :size="20" /></div>
        安宁宠物告别
      </div>
      <router-link v-for="n in navs" :key="n.path" :to="n.path" :class="{ on: isOn(n.path) }">{{ n.name }}</router-link>
      <div class="sp"></div>
      <a class="tel"><Icon name="phone" :size="15" /> 400-800-1234</a>
      <el-dropdown trigger="click" @command="onCommand">
        <span class="me">
          <img :src="user.avatar || '/uploads/seed/avatar/05.jpg'" alt="头像">
          <span>{{ user.realName || '宠主' }}</span>
        </span>
        <template #dropdown>
          <el-dropdown-menu>
            <el-dropdown-item command="profile">个人中心</el-dropdown-item>
            <el-dropdown-item command="pets">我的宠物</el-dropdown-item>
            <el-dropdown-item command="logout" divided>退出登录</el-dropdown-item>
          </el-dropdown-menu>
        </template>
      </el-dropdown>
    </header>

    <router-view v-slot="{ Component }">
      <transition name="fade" mode="out-in">
        <component :is="Component" />
      </transition>
    </router-view>

    <footer class="foot">
      <div class="wrap">
        <div class="cols">
          <div>
            <b>安宁宠物告别</b>
            <p>24 小时接待 · 30 分钟专员响应<br>单独火化全程录像 · 骨灰编号唯一可查</p>
          </div>
          <div>
            <b>服务</b>
            <p><router-link to="/portal/booking">在线预约</router-link><br><router-link to="/portal/orders">我的订单</router-link></p>
          </div>
          <div>
            <b>纪念</b>
            <p><router-link to="/portal/memorial">纪念页</router-link><br><router-link to="/portal/goods">纪念品</router-link></p>
          </div>
          <div>
            <b>联系我们</b>
            <p>400-800-1234<br>杭州市滨江区江南大道 128 号</p>
          </div>
        </div>
        <div class="cp">© 2026 安宁宠物告别 · 浙ICP备 2026000000 号 · 仅用于毕业设计演示</div>
      </div>
    </footer>
  </div>
</template>

<script setup>
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Icon from '@/components/Icon.vue'
import { userState, clearSession } from '@/store/user'

const route = useRoute()
const router = useRouter()
const user = computed(() => userState.user || {})

const navs = [
  { name: '首页', path: '/portal/home' },
  { name: '在线预约', path: '/portal/booking' },
  { name: '我的宠物', path: '/portal/pets' },
  { name: '我的订单', path: '/portal/orders' },
  { name: '纪念页', path: '/portal/memorial' },
  { name: '纪念品', path: '/portal/goods' },
  { name: '公告', path: '/portal/notices' }
]

function isOn(path) {
  return route.path === path || route.path.startsWith(path + '/')
}

function onCommand(c) {
  if (c === 'profile') router.push('/portal/profile')
  if (c === 'pets') router.push('/portal/pets')
  if (c === 'logout') {
    clearSession()
    router.push('/login')
  }
}
</script>

<style scoped>
.portal { background: var(--bg); min-height: 100vh; display: flex; flex-direction: column; }
.pnav {
  height: 68px; background: rgba(255, 255, 255, .94); backdrop-filter: blur(8px);
  border-bottom: 1px solid var(--line); display: flex; align-items: center; gap: 26px;
  padding: 0 32px; position: sticky; top: 0; z-index: 10;
}
.brand { display: flex; align-items: center; gap: 10px; font-size: 16px; font-weight: 600; letter-spacing: .5px; }
.brand .logo { width: 36px; height: 36px; border-radius: 11px; background: var(--brand); display: grid; place-items: center; color: #fff; }
.pnav a { color: var(--t2); font-size: 14px; }
.pnav a:hover { color: var(--brand-d); }
.pnav a.on { color: var(--brand-d); font-weight: 600; }
.sp { flex: 1; }
.tel { display: flex; align-items: center; gap: 6px; font-size: 13px; color: var(--brand-d); }
.me { display: flex; align-items: center; gap: 8px; cursor: pointer; color: var(--t1); font-size: 14px; }
.me img { width: 32px; height: 32px; border-radius: 50%; object-fit: cover; }
.foot { border-top: 1px solid var(--line); margin-top: 56px; padding: 32px 0 26px; background: #fff; }
.foot .wrap { max-width: 1240px; margin: 0 auto; padding: 0 24px; }
.foot .cols { display: grid; grid-template-columns: 1.6fr 1fr 1fr 1fr; gap: 24px; color: var(--t2); font-size: 13px; }
.foot b { color: var(--t1); font-size: 14px; display: block; margin-bottom: 8px; }
.foot p { margin: 0; line-height: 1.9; }
.foot .cp { border-top: 1px solid var(--line); margin-top: 22px; padding-top: 16px; color: var(--t3); font-size: 12px; }
.fade-enter-active, .fade-leave-active { transition: opacity .18s; }
.fade-enter-from, .fade-leave-to { opacity: 0; }
</style>
