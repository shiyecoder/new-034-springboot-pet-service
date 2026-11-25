import http from './request'

/** 认证 */
export const authApi = {
  login: data => http.post('/auth/login', data),
  register: data => http.post('/auth/register', data),
  profile: () => http.get('/auth/profile'),
  updateProfile: data => http.put('/auth/profile', data),
  password: data => http.put('/auth/password', data)
}

/** 字典 */
export const dictApi = {
  all: () => http.get('/dict/all'),
  one: t => http.get('/dict/' + t)
}

/** 宠物档案 */
export const petApi = {
  list: p => http.get('/pet/list', { params: p }),
  mine: () => http.get('/pet/mine'),
  detail: id => http.get('/pet/' + id),
  add: d => http.post('/pet', d),
  update: (id, d) => http.put('/pet/' + id, d),
  remove: id => http.delete('/pet/' + id)
}

/** 服务项目与定价 */
export const serviceApi = {
  list: p => http.get('/service-item/list', { params: p }),
  add: d => http.post('/service-item', d),
  update: (id, d) => http.put('/service-item/' + id, d),
  remove: id => http.delete('/service-item/' + id)
}

/** 订单 */
export const orderApi = {
  list: p => http.get('/order/list', { params: p }),
  detail: id => http.get('/order/' + id),
  create: d => http.post('/order', d),
  accept: id => http.put(`/order/${id}/accept`),
  assign: (id, d) => http.put(`/order/${id}/assign`, d),
  pickup: id => http.put(`/order/${id}/pickup`),
  complete: id => http.put(`/order/${id}/complete`),
  countByStatus: () => http.get('/order/count-by-status')
}

/** 火化登记 */
export const cremationApi = {
  list: p => http.get('/cremation/list', { params: p }),
  detail: id => http.get('/cremation/' + id),
  add: d => http.post('/cremation', d),
  finish: (id, d) => http.put(`/cremation/${id}/finish`, d),
  video: (id, d) => http.put(`/cremation/${id}/video`, d)
}

/** 骨灰寄存 */
export const storageApi = {
  list: p => http.get('/storage/list', { params: p }),
  add: d => http.post('/storage', d),
  renew: (id, d) => http.put(`/storage/${id}/renew`, d),
  take: id => http.put(`/storage/${id}/take`),
  expiring: days => http.get('/storage/expiring', { params: { days } })
}

/** 纪念页 */
export const memorialApi = {
  list: p => http.get('/memorial/list', { params: p }),
  byPet: id => http.get('/memorial/by-pet/' + id),
  detail: id => http.get('/memorial/' + id),
  add: d => http.post('/memorial', d),
  update: (id, d) => http.put('/memorial/' + id, d),
  remove: id => http.delete('/memorial/' + id),
  wall: limit => http.get('/memorial/wall', { params: { limit } })
}

/** 纪念品与定制订单 */
export const goodsApi = {
  list: p => http.get('/goods/list', { params: p }),
  add: d => http.post('/goods', d),
  update: (id, d) => http.put('/goods/' + id, d),
  remove: id => http.delete('/goods/' + id),
  createOrder: d => http.post('/goods/order', d),
  orders: p => http.get('/goods/order/list', { params: p }),
  setStatus: (id, d) => http.put(`/goods/order/${id}/status`, d)
}

/** 提醒 */
export const remindApi = {
  list: p => http.get('/remind/list', { params: p }),
  scan: () => http.post('/remind/scan'),
  send: id => http.put(`/remind/${id}/send`)
}

/** 统计 */
export const statApi = {
  dashboard: () => http.get('/stat/dashboard'),
  workbench: () => http.get('/stat/workbench')
}

/** 公告 */
export const noticeApi = {
  list: p => http.get('/notice/list', { params: p }),
  detail: id => http.get('/notice/' + id),
  add: d => http.post('/notice', d),
  update: (id, d) => http.put('/notice/' + id, d),
  remove: id => http.delete('/notice/' + id),
  latest: () => http.get('/notice/latest')
}

/** 账号 / 角色 / 菜单 / 日志 */
export const userApi = {
  list: p => http.get('/user/list', { params: p }),
  byRole: r => http.get('/user/by-role/' + r),
  add: d => http.post('/user', d),
  update: (id, d) => http.put('/user/' + id, d),
  reset: id => http.put(`/user/${id}/reset-password`),
  remove: id => http.delete('/user/' + id)
}

export const roleApi = {
  list: () => http.get('/role/list'),
  add: d => http.post('/role', d),
  update: (id, d) => http.put('/role/' + id, d),
  remove: id => http.delete('/role/' + id),
  menus: id => http.get(`/role/${id}/menus`),
  assign: (id, d) => http.put(`/role/${id}/menus`, d),
  menuTree: () => http.get('/role/menu-tree')
}

export const menuApi = {
  routes: () => http.get('/menu/routes'),
  tree: () => http.get('/menu/tree'),
  add: d => http.post('/menu', d),
  update: (id, d) => http.put('/menu/' + id, d),
  remove: id => http.delete('/menu/' + id)
}

export const logApi = {
  list: p => http.get('/log/list', { params: p })
}

/** 公开接口（无需登录） */
export const publicApi = {
  home: () => http.get('/public/home'),
  memorial: petId => http.get('/public/memorial/' + petId),
  services: () => http.get('/public/services'),
  goods: () => http.get('/public/goods')
}

/** 文件上传地址（供 el-upload 用） */
export const UPLOAD_URL = '/api/file/upload'
