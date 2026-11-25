<template>
  <div class="profile">
    <div class="card left">
      <div class="avatar-wrap">
        <el-upload :action="UPLOAD_URL" :headers="headers" :show-file-list="false" accept="image/*" :on-success="onAvatar">
          <div class="avatar">
            <img :src="form.avatar || '/uploads/seed/avatar/01.jpg'" alt="头像">
            <div class="mask"><Icon name="photo" :size="18" /><span>更换头像</span></div>
          </div>
        </el-upload>
      </div>
      <h3>{{ form.realName }}</h3>
      <p class="role">{{ roleName }} · {{ form.orgName }}</p>
      <div class="meta">
        <div><span>账号</span><b>{{ form.username }}</b></div>
        <div><span>手机号</span><b>{{ form.phone }}</b></div>
        <div><span>注册时间</span><b>{{ $fmtDate(form.createTime) }}</b></div>
        <div><span>最后登录</span><b>{{ $fmt(form.lastLoginAt) }}</b></div>
      </div>
      <div class="perms">
        <div class="pt">我的权限点</div>
        <span v-for="p in permissions" :key="p" class="chip">{{ p }}</span>
        <span v-if="!permissions.length" class="muted">—</span>
      </div>
    </div>

    <div class="right">
      <div class="card">
        <div class="card-h"><h2>基本资料</h2></div>
        <el-form :model="form" label-width="90px" style="max-width:420px">
          <el-form-item label="姓名"><el-input v-model="form.realName" /></el-form-item>
          <el-form-item label="手机号"><el-input v-model="form.phone" maxlength="11" /></el-form-item>
          <el-form-item label="所属"><el-input v-model="form.orgName" /></el-form-item>
          <el-form-item>
            <el-button type="primary" :loading="saving" @click="saveProfile">保存资料</el-button>
          </el-form-item>
        </el-form>
      </div>

      <div class="card" style="margin-top:16px">
        <div class="card-h"><h2>修改密码</h2></div>
        <el-form :model="pwd" label-width="90px" style="max-width:420px">
          <el-form-item label="原密码"><el-input v-model="pwd.oldPassword" type="password" show-password /></el-form-item>
          <el-form-item label="新密码"><el-input v-model="pwd.newPassword" type="password" show-password placeholder="至少 6 位" /></el-form-item>
          <el-form-item label="确认密码"><el-input v-model="pwd.confirm" type="password" show-password /></el-form-item>
          <el-form-item>
            <el-button type="primary" :loading="saving" @click="savePwd">修改密码</el-button>
          </el-form-item>
        </el-form>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { authApi, UPLOAD_URL } from '@/api'
import { userState, roleName, refreshProfile } from '@/store/user'

const form = reactive({ id: null, username: '', realName: '', phone: '', orgName: '', avatar: '', createTime: '', lastLoginAt: '' })
const pwd = reactive({ oldPassword: '', newPassword: '', confirm: '' })
const saving = ref(false)
const permissions = computed(() => userState.permissions || [])
const headers = computed(() => ({ Authorization: 'Bearer ' + localStorage.getItem('token') }))

async function load() {
  const d = await authApi.profile()
  Object.assign(form, d)
}

async function onAvatar(res) {
  if (res.code !== 200) return
  form.avatar = res.data.url
  await authApi.updateProfile({ realName: form.realName, phone: form.phone, avatar: form.avatar })
  await refreshProfile()
  ElMessage.success('头像已更新，右上角已同步')
}

async function saveProfile() {
  if (!/^1\d{10}$/.test(form.phone)) return ElMessage.warning('请填写 11 位手机号')
  saving.value = true
  try {
    await authApi.updateProfile({ realName: form.realName, phone: form.phone, avatar: form.avatar })
    await refreshProfile()
    ElMessage.success('资料已保存')
  } finally {
    saving.value = false
  }
}

async function savePwd() {
  if (!pwd.oldPassword) return ElMessage.warning('请输入原密码')
  if (!pwd.newPassword || pwd.newPassword.length < 6) return ElMessage.warning('新密码至少 6 位')
  if (pwd.newPassword !== pwd.confirm) return ElMessage.warning('两次输入不一致')
  saving.value = true
  try {
    await authApi.password({ oldPassword: pwd.oldPassword, newPassword: pwd.newPassword })
    ElMessage.success('密码已修改')
    pwd.oldPassword = ''
    pwd.newPassword = ''
    pwd.confirm = ''
  } finally {
    saving.value = false
  }
}

onMounted(load)
</script>

<style scoped>
.profile { display: grid; grid-template-columns: 320px 1fr; gap: 16px; align-items: start; }
.avatar-wrap { display: flex; justify-content: center; margin-bottom: 14px; }
.avatar { width: 104px; height: 104px; border-radius: 50%; overflow: hidden; position: relative; cursor: pointer; }
.avatar img { width: 100%; height: 100%; object-fit: cover; }
.avatar .mask {
  position: absolute; inset: 0; background: rgba(31, 51, 47, .55); color: #fff;
  display: flex; flex-direction: column; align-items: center; justify-content: center;
  gap: 3px; font-size: 11px; opacity: 0; transition: .16s;
}
.avatar:hover .mask { opacity: 1; }
.left h3 { text-align: center; font-size: 18px; font-weight: 600; }
.left .role { text-align: center; color: var(--t2); font-size: 13px; margin: 2px 0 18px; }
.meta { display: flex; flex-direction: column; gap: 10px; border-top: 1px solid var(--line); padding-top: 16px; }
.meta div { display: flex; justify-content: space-between; font-size: 13px; }
.meta span { color: var(--t3); }
.meta b { font-weight: 500; }
.perms { border-top: 1px solid var(--line); margin-top: 16px; padding-top: 14px; }
.pt { font-size: 13px; color: var(--t3); margin-bottom: 8px; }
.chip { display: inline-block; font-size: 11px; background: var(--brand-l); color: var(--brand-d); border-radius: 999px; padding: 2px 8px; margin: 0 6px 6px 0; }
</style>
