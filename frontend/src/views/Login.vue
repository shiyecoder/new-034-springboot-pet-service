<template>
  <div class="login">
    <section class="art">
      <img class="bg" :src="banner" alt="黄昏草地">
      <div class="mask"></div>
      <div class="art-in">
        <div class="brand">
          <div class="logo"><Icon name="paw" :size="22" /></div>
          <div>
            <b>安宁宠物告别</b>
            <small>AN NING PET FAREWELL</small>
          </div>
        </div>
        <div class="copy">
          <h2>好好说一声再见，<br>让每一份陪伴都被记住</h2>
          <p>预约、接送、单独或集体火化、骨灰寄存与纪念页，全流程节点可查，不留一处模糊。</p>
        </div>
        <div class="kpis">
          <div><b class="num">4,860</b><span>累计服务家庭</span></div>
          <div><b class="num">30<i>分钟</i></b><span>专员响应</span></div>
          <div><b class="num">100%</b><span>单独火化录像</span></div>
        </div>
      </div>
    </section>

    <section class="panel">
      <div class="box">
        <h1>{{ mode === 'login' ? '欢迎回来' : '创建宠主账号' }}</h1>
        <p class="sub">{{ mode === 'login' ? '请使用分配给你的账号登录' : '注册后即可在线预约与创建纪念页' }}</p>

        <template v-if="mode === 'login'">
          <el-form :model="form" :rules="rules" ref="loginRef" label-position="top" @submit.prevent>
            <el-form-item label="账号" prop="username">
              <el-input v-model="form.username" size="large" placeholder="请输入账号" autocomplete="username">
                <template #prefix><Icon name="user" :size="16" /></template>
              </el-input>
            </el-form-item>
            <el-form-item label="密码" prop="password">
              <el-input v-model="form.password" type="password" size="large" show-password
                        placeholder="请输入密码" autocomplete="current-password" @keyup.enter="doLogin">
                <template #prefix><Icon name="lock" :size="16" /></template>
              </el-input>
            </el-form-item>
            <div class="row">
              <el-checkbox v-model="remember">记住账号</el-checkbox>
              <a class="link" @click="tip">忘记密码？</a>
            </div>
            <el-button type="primary" size="large" class="submit" :loading="loading" @click="doLogin">登 录</el-button>
            <div class="switch">还没有账号？<a @click="mode = 'register'">注册宠主账号</a></div>
          </el-form>

          <div class="quick">
            <div class="qt">演示账号（点击自动填入）</div>
            <div class="chips">
              <span v-for="a in accounts" :key="a.u" class="chip" @click="fill(a)">
                {{ a.label }}<i>{{ a.u }}</i>
              </span>
            </div>
          </div>
        </template>

        <template v-else>
          <el-form :model="reg" :rules="regRules" ref="regRef" label-position="top">
            <el-form-item label="账号" prop="username">
              <el-input v-model="reg.username" size="large" placeholder="4 位以上，用于登录" />
            </el-form-item>
            <el-form-item label="姓名" prop="realName">
              <el-input v-model="reg.realName" size="large" placeholder="怎么称呼你" />
            </el-form-item>
            <el-form-item label="手机号" prop="phone">
              <el-input v-model="reg.phone" size="large" placeholder="11 位手机号，用于专员联系" />
            </el-form-item>
            <el-form-item label="密码" prop="password">
              <el-input v-model="reg.password" type="password" size="large" show-password placeholder="6 位以上" />
            </el-form-item>
            <el-button type="primary" size="large" class="submit" :loading="loading" @click="doRegister">注册</el-button>
            <div class="switch">已有账号？<a @click="mode = 'login'">直接登录</a></div>
          </el-form>
        </template>
      </div>
      <div class="foot">仅用于毕业设计演示 · 数据均为虚构</div>
    </section>
  </div>
</template>

<script setup>
import { ref, reactive } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { authApi } from '@/api'
import { setSession, homePath } from '@/store/user'

const router = useRouter()
const route = useRoute()
const banner = '/uploads/seed/banner/01.jpg'
const mode = ref('login')
const loading = ref(false)
const remember = ref(true)
const loginRef = ref()
const regRef = ref()

const form = reactive({ username: 'admin', password: 'admin123' })
const reg = reactive({ username: '', realName: '', phone: '', password: '' })

const rules = {
  username: [{ required: true, message: '请输入账号', trigger: 'blur' }],
  password: [{ required: true, message: '请输入密码', trigger: 'blur' }]
}
const regRules = {
  username: [{ required: true, min: 4, message: '账号至少 4 位', trigger: 'blur' }],
  realName: [{ required: true, message: '请填写姓名', trigger: 'blur' }],
  phone: [{ required: true, pattern: /^1\d{10}$/, message: '请填写 11 位手机号', trigger: 'blur' }],
  password: [{ required: true, min: 6, message: '密码至少 6 位', trigger: 'blur' }]
}

const accounts = [
  { label: '管理员', u: 'admin', p: 'admin123' },
  { label: '服务专员', u: 'staff01', p: '123456' },
  { label: '火化师', u: 'cremator01', p: '123456' },
  { label: '宠主', u: 'owner01', p: '123456' }
]

function fill(a) {
  form.username = a.u
  form.password = a.p
  ElMessage.success(`已填入${a.label}账号`)
}

function tip() {
  ElMessage.info('演示环境请联系管理员重置：admin / admin123')
}

async function doLogin() {
  const ok = await loginRef.value.validate().catch(() => false)
  if (!ok) return
  loading.value = true
  try {
    const data = await authApi.login({ username: form.username, password: form.password })
    setSession(data)
    ElMessage.success(`欢迎回来，${data.userInfo.realName}`)
    const redirect = route.query.redirect
    router.push(redirect || homePath())
  } finally {
    loading.value = false
  }
}

async function doRegister() {
  const ok = await regRef.value.validate().catch(() => false)
  if (!ok) return
  loading.value = true
  try {
    await authApi.register({ ...reg })
    ElMessage.success('注册成功，请登录')
    form.username = reg.username
    form.password = reg.password
    mode.value = 'login'
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.login { display: grid; grid-template-columns: 1.08fr .92fr; min-height: 100vh; background: #fff; }
.art { position: relative; overflow: hidden; display: flex; align-items: flex-end; }
.art .bg { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
.mask {
  position: absolute; inset: 0;
  background: linear-gradient(150deg, rgba(31, 51, 47, .86), rgba(47, 75, 71, .72) 45%, rgba(58, 46, 36, .82));
}
.art-in { position: relative; padding: 48px; width: 100%; color: #fff; }
.brand { display: flex; align-items: center; gap: 12px; margin-bottom: 34px; }
.brand .logo { width: 44px; height: 44px; border-radius: 13px; background: var(--brand); display: grid; place-items: center; }
.brand b { font-size: 16px; letter-spacing: 2px; }
.brand small { display: block; font-size: 10px; letter-spacing: 2px; color: #A9BDB7; }
.copy h2 { font-size: 36px; line-height: 1.42; font-weight: 600; letter-spacing: .5px; }
.copy p { color: #C9D8D3; margin: 16px 0 0; max-width: 460px; }
.kpis { display: flex; gap: 40px; margin-top: 34px; }
.kpis b { display: block; font-size: 26px; font-weight: 600; }
.kpis b i { font-size: 13px; font-style: normal; margin-left: 3px; color: #D8C3A5; }
.kpis span { font-size: 12px; color: #A9BDB7; }
.panel { display: flex; flex-direction: column; align-items: center; justify-content: center; padding: 32px; position: relative; }
.box { width: 380px; }
.box h1 { font-size: 28px; font-weight: 600; }
.box .sub { color: var(--t2); margin: 8px 0 26px; }
.row { display: flex; justify-content: space-between; align-items: center; margin-bottom: 20px; }
.link { color: var(--brand); font-size: 13px; cursor: pointer; }
.submit { width: 100%; height: 44px; font-size: 15px; letter-spacing: 2px; }
.switch { text-align: center; margin-top: 18px; font-size: 13px; color: var(--t2); }
.switch a { color: var(--brand); cursor: pointer; }
.quick { margin-top: 26px; padding-top: 18px; border-top: 1px solid var(--line); }
.quick .qt { font-size: 12px; color: var(--t3); margin-bottom: 10px; }
.chips { display: flex; flex-wrap: wrap; gap: 8px; }
.chip {
  font-size: 12px; padding: 5px 10px; border-radius: 999px; background: #F7F4EF;
  color: var(--t2); cursor: pointer; border: 1px solid var(--line);
}
.chip:hover { border-color: var(--brand); color: var(--brand-d); background: var(--brand-l); }
.chip i { font-style: normal; color: var(--t3); margin-left: 6px; }
.foot { position: absolute; bottom: 18px; font-size: 12px; color: var(--t3); }
</style>
