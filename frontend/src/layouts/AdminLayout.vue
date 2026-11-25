<template>
  <div class="shell" :class="'skin-' + role">
    <aside class="side">
      <div class="brand">
        <div class="logo"><Icon :name="role === 'cremator' ? 'flame' : role === 'staff' ? 'truck' : 'paw'" :size="20" /></div>
        <div>
          <b>{{ brand }}</b>
          <small>{{ subBrand }}</small>
        </div>
      </div>

      <nav class="nav">
        <template v-for="m in menuTree" :key="m.id">
          <div v-if="m.children && m.children.length" class="grp">{{ m.name }}</div>
          <router-link v-if="!m.children || !m.children.length" :to="m.path || '/'" class="item"
                       :class="{ on: isOn(m.path) }">
            <Icon :name="m.icon" :size="17" /><span>{{ m.name }}</span>
          </router-link>
          <router-link v-for="c in (m.children || [])" :key="c.id" :to="c.path || '/'" class="item"
                       :class="{ on: isOn(c.path) }">
            <Icon :name="c.icon" :size="17" /><span>{{ c.name }}</span>
          </router-link>
        </template>
      </nav>

      <div class="me">
        <img :src="user.avatar || '/uploads/seed/avatar/01.jpg'" alt="头像">
        <div class="who">
          <b>{{ user.realName }}</b>
          <small>{{ roleName }}</small>
        </div>
        <el-dropdown trigger="click" @command="onCommand">
          <span class="more"><Icon name="menu" :size="16" /></span>
          <template #dropdown>
            <el-dropdown-menu>
              <el-dropdown-item command="profile">个人中心</el-dropdown-item>
              <el-dropdown-item command="logout" divided>退出登录</el-dropdown-item>
            </el-dropdown-menu>
          </template>
        </el-dropdown>
      </div>
    </aside>

    <div class="main">
      <header class="top">
        <h1>{{ pageTitle }}</h1>
        <span class="crumb">/ {{ roleName }}工作台</span>
        <div class="sp"></div>
        <div class="today">{{ todayText }}</div>
        <div class="bell" :title="pendingText" @click="goRemind">
          <Icon name="bell" :size="17" />
          <i v-if="pending > 0"></i>
        </div>
      </header>
      <div class="content">
        <router-view v-slot="{ Component }">
          <transition name="fade" mode="out-in">
            <component :is="Component" />
          </transition>
        </router-view>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { userState, roleName, homePath, clearSession } from '@/store/user'
import { remindApi } from '@/api'

const route = useRoute()
const router = useRouter()
const user = computed(() => userState.user || {})
const role = computed(() => user.value.roleCode || 'admin')
const pending = ref(0)

const brand = computed(() => (role.value === 'cremator' ? '火化工作台' : role.value === 'staff' ? '调度台' : '安宁宠物告别'))
const subBrand = computed(() => (role.value === 'cremator' ? '火化师 · 编号与录像'
  : role.value === 'staff' ? '服务专员 · 上门接送' : '运营管理后台'))

// 侧边栏按角色从 /api/menu/routes 取（登录时已带回），菜单管理本身 visible=0 不会出现
const menuTree = computed(() => userState.menus || [])

const pageTitle = computed(() => route.meta.title || '')
const todayText = computed(() => {
  const d = new Date()
  const w = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'][d.getDay()]
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')} ${w}`
})
const pendingText = computed(() => (pending.value ? `${pending.value} 条待处理提醒` : '暂无待处理提醒'))

function isOn(path) {
  if (!path) return false
  return route.path === path || route.path.startsWith(path + '/')
}

async function goRemind() {
  if (role.value === 'admin' || role.value === 'staff') router.push('/reminds')
  else ElMessage.info(pendingText.value)
}

function onCommand(c) {
  if (c === 'profile') router.push('/profile')
  if (c === 'logout') {
    clearSession()
    router.push('/login')
  }
}

onMounted(async () => {
  try {
    const d = await remindApi.list({ page: 1, size: 1, status: 0 })
    pending.value = d.total || 0
  } catch (e) {
    pending.value = 0
  }
})
</script>

<style scoped>
.shell { display: grid; grid-template-columns: 220px 1fr; min-height: 100vh; }
.side {
  background: linear-gradient(180deg, #2F4B47, #1F332F);
  color: #E9EFEC; padding: 20px 0; display: flex; flex-direction: column;
  position: sticky; top: 0; height: 100vh;
}
.skin-cremator .side { background: linear-gradient(180deg, #262C2B, #171C1B); }
.brand { display: flex; align-items: center; gap: 10px; padding: 0 20px 18px; border-bottom: 1px solid rgba(255, 255, 255, .1); }
.brand .logo { width: 34px; height: 34px; border-radius: 10px; background: var(--brand); display: grid; place-items: center; color: #fff; }
.brand b { font-size: 15px; letter-spacing: .5px; }
.brand small { display: block; font-size: 11px; color: #A9BDB7; }
.nav { padding: 14px 12px; display: flex; flex-direction: column; gap: 2px; overflow: auto; flex: 1; }
.nav .grp { font-size: 11px; letter-spacing: 1px; color: #7F9891; padding: 14px 12px 6px; }
.item { display: flex; align-items: center; gap: 10px; padding: 10px 12px; border-radius: 9px; color: #C9D8D3; font-size: 14px; }
.item:hover { background: rgba(255, 255, 255, .07); color: #fff; }
.item.on { background: var(--brand); color: #fff; font-weight: 500; }
.me { margin-top: auto; padding: 14px 16px 6px; border-top: 1px solid rgba(255, 255, 255, .1); display: flex; align-items: center; gap: 10px; }
.me img { width: 32px; height: 32px; border-radius: 50%; object-fit: cover; }
.me .who { flex: 1; min-width: 0; font-size: 13px; color: #C9D8D3; }
.me .who b { display: block; font-weight: 500; }
.me .who small { color: #8FA7A1; font-size: 11px; }
.more { color: #C9D8D3; cursor: pointer; display: grid; place-items: center; width: 26px; height: 26px; border-radius: 6px; }
.more:hover { background: rgba(255, 255, 255, .1); }
.main { min-width: 0; display: flex; flex-direction: column; }
.top { height: 60px; background: #fff; border-bottom: 1px solid var(--line); display: flex; align-items: center; gap: 12px; padding: 0 22px; position: sticky; top: 0; z-index: 5; }
.top h1 { font-size: 17px; font-weight: 600; }
.top .crumb { color: var(--t3); font-size: 13px; }
.top .sp { flex: 1; }
.top .today { font-size: 13px; color: var(--t3); }
.bell { width: 34px; height: 34px; border-radius: 9px; border: 1px solid var(--line); display: grid; place-items: center; color: var(--t2); position: relative; cursor: pointer; }
.bell:hover { border-color: var(--brand); color: var(--brand); }
.bell i { position: absolute; top: 6px; right: 7px; width: 6px; height: 6px; border-radius: 50%; background: var(--danger); }
.content { padding: 20px; flex: 1; background: #F2F3F1; }
.fade-enter-active, .fade-leave-active { transition: opacity .18s; }
.fade-enter-from, .fade-leave-to { opacity: 0; }
</style>
