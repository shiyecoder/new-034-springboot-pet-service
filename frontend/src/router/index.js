import { createRouter, createWebHistory } from 'vue-router'
import { userState, homePath } from '@/store/user'

const ADMIN = ['admin']
const BACK = ['admin', 'staff', 'cremator']
const STAFF = ['staff', 'admin']
const CREMATOR = ['cremator', 'admin']

const routes = [
  { path: '/login', component: () => import('@/views/Login.vue'), meta: { public: true } },

  {
    path: '/',
    component: () => import('@/layouts/AdminLayout.vue'),
    redirect: () => homePath(),
    children: [
      { path: 'dashboard', component: () => import('@/views/admin/Dashboard.vue'), meta: { title: '数据看板', roles: ADMIN } },
      { path: 'orders', component: () => import('@/views/admin/Orders.vue'), meta: { title: '服务订单', roles: ADMIN } },
      { path: 'pets', component: () => import('@/views/admin/Pets.vue'), meta: { title: '宠物档案', roles: BACK } },
      { path: 'cremations', component: () => import('@/views/admin/Cremations.vue'), meta: { title: '火化登记', roles: CREMATOR } },
      { path: 'storages', component: () => import('@/views/admin/Storages.vue'), meta: { title: '骨灰寄存', roles: BACK } },
      { path: 'memorials', component: () => import('@/views/admin/Memorials.vue'), meta: { title: '纪念页', roles: ADMIN } },
      { path: 'goods', component: () => import('@/views/admin/Goods.vue'), meta: { title: '纪念品', roles: ADMIN } },
      { path: 'goods-orders', component: () => import('@/views/admin/GoodsOrders.vue'), meta: { title: '纪念品订单', roles: ADMIN } },
      { path: 'services', component: () => import('@/views/admin/Services.vue'), meta: { title: '服务定价', roles: ADMIN } },
      { path: 'reminds', component: () => import('@/views/admin/Reminds.vue'), meta: { title: '寄存提醒', roles: STAFF } },
      { path: 'notices', component: () => import('@/views/admin/Notices.vue'), meta: { title: '公告管理', roles: BACK } },
      { path: 'users', component: () => import('@/views/admin/Users.vue'), meta: { title: '账号管理', roles: ADMIN } },
      { path: 'roles', component: () => import('@/views/admin/Roles.vue'), meta: { title: '角色管理', roles: ADMIN } },
      { path: 'menus', component: () => import('@/views/admin/Menus.vue'), meta: { title: '菜单管理', roles: ADMIN } },
      { path: 'logs', component: () => import('@/views/admin/Logs.vue'), meta: { title: '操作日志', roles: ADMIN } },
      { path: 'dispatch', component: () => import('@/views/staff/Dispatch.vue'), meta: { title: '待接单池', roles: STAFF } },
      { path: 'my-orders', component: () => import('@/views/staff/MyOrders.vue'), meta: { title: '我的在途', roles: STAFF } },
      { path: 'cremation-today', component: () => import('@/views/cremator/Today.vue'), meta: { title: '今日火化', roles: CREMATOR } },
      { path: 'cremation-records', component: () => import('@/views/cremator/Records.vue'), meta: { title: '火化记录', roles: CREMATOR } },
      { path: 'profile', component: () => import('@/views/Profile.vue'), meta: { title: '个人中心', roles: BACK } }
    ]
  },

  {
    path: '/portal',
    component: () => import('@/layouts/PortalLayout.vue'),
    redirect: '/portal/home',
    children: [
      { path: 'home', component: () => import('@/views/portal/Home.vue'), meta: { title: '首页', roles: ['owner'] } },
      { path: 'booking', component: () => import('@/views/portal/Booking.vue'), meta: { title: '在线预约', roles: ['owner'] } },
      { path: 'pets', component: () => import('@/views/portal/MyPets.vue'), meta: { title: '我的宠物', roles: ['owner'] } },
      { path: 'orders', component: () => import('@/views/portal/MyOrders.vue'), meta: { title: '我的订单', roles: ['owner'] } },
      { path: 'orders/:id', component: () => import('@/views/portal/OrderDetail.vue'), meta: { title: '订单详情', roles: ['owner'] } },
      { path: 'memorial', component: () => import('@/views/portal/MemorialList.vue'), meta: { title: '纪念页', roles: ['owner'] } },
      { path: 'memorial/:petId', component: () => import('@/views/portal/MemorialDetail.vue'), meta: { title: '纪念页', roles: ['owner'] } },
      { path: 'goods', component: () => import('@/views/portal/Goods.vue'), meta: { title: '纪念品', roles: ['owner'] } },
      { path: 'notices', component: () => import('@/views/portal/Notices.vue'), meta: { title: '公告', roles: ['owner'] } },
      { path: 'profile', component: () => import('@/views/Profile.vue'), meta: { title: '个人中心', roles: ['owner'] } }
    ]
  },

  { path: '/:pathMatch(.*)*', redirect: () => homePath() }
]

const router = createRouter({
  history: createWebHistory(),
  routes,
  scrollBehavior: () => ({ top: 0 })
})

router.beforeEach((to) => {
  const token = localStorage.getItem('token')
  if (to.meta.public) return true
  if (!token) return { path: '/login', query: { redirect: to.fullPath } }
  const role = userState.user?.roleCode
  if (to.meta.roles && role && !to.meta.roles.includes(role)) return { path: homePath() }
  return true
})

export default router
