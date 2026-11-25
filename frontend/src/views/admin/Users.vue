<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-input v-model="q.keyword" placeholder="账号 / 姓名 / 手机号" clearable @keyup.enter="load(1)" />
        <el-select v-model="q.roleCode" placeholder="全部角色" clearable>
          <el-option v-for="d in dict.roleCode" :key="d.value" :label="d.label" :value="d.value" />
        </el-select>
        <el-select v-model="q.status" placeholder="全部状态" clearable>
          <el-option label="正常" :value="1" /><el-option label="禁用" :value="0" />
        </el-select>
        <el-button type="primary" @click="load(1)">查询</el-button>
        <div style="flex:1"></div>
        <el-button type="primary" @click="openAdd"><Icon name="plus" :size="14" style="margin-right:4px" />新增账号</el-button>
      </div>

      <el-table :data="rows" v-loading="loading">
        <el-table-column label="头像" width="70">
          <template #default="{ row }"><img class="avatar" :src="row.avatar" alt=""></template>
        </el-table-column>
        <el-table-column prop="username" label="账号" min-width="110" />
        <el-table-column prop="realName" label="姓名" min-width="90" />
        <el-table-column prop="phone" label="手机号" min-width="120" />
        <el-table-column label="角色" min-width="100">
          <template #default="{ row }">
            <el-tag effect="light" round :type="row.roleCode === 'admin' ? 'danger' : row.roleCode === 'owner' ? 'info' : 'success'">
              {{ row.title || row.roleCode }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="orgName" label="所属" min-width="200" show-overflow-tooltip />
        <el-table-column label="状态" min-width="80">
          <template #default="{ row }">
            <span :class="row.status === 1 ? 'ok' : 'off'">●</span> {{ row.status === 1 ? '正常' : '禁用' }}
          </template>
        </el-table-column>
        <el-table-column label="最后登录" min-width="140">
          <template #default="{ row }">{{ row.lastLoginAt ? $fmt(row.lastLoginAt) : '—' }}</template>
        </el-table-column>
        <el-table-column label="操作" min-width="180" align="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="warning" @click="reset(row)">重置密码</el-button>
            <el-button link type="danger" @click="remove(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>

      <div class="pager">
        <el-pagination background layout="total, sizes, prev, pager, next" :total="total"
                       :page-size="q.size" :current-page="q.page" :page-sizes="[10, 20, 50]"
                       @size-change="s => { q.size = s; load(1) }" @current-change="load" />
      </div>
    </div>

    <el-dialog v-model="dlg" :title="form.id ? '编辑账号' : '新增账号'" width="520px">
      <el-form :model="form" label-width="80px">
        <el-form-item label="账号"><el-input v-model="form.username" :disabled="!!form.id" placeholder="4 位以上" /></el-form-item>
        <el-form-item label="姓名"><el-input v-model="form.realName" /></el-form-item>
        <el-form-item label="手机号"><el-input v-model="form.phone" placeholder="11 位手机号" /></el-form-item>
        <el-form-item label="角色">
          <el-select v-model="form.roleCode" style="width:100%">
            <el-option v-for="d in dict.roleCode" :key="d.value" :label="d.label" :value="d.value" />
          </el-select>
        </el-form-item>
        <el-form-item label="所属"><el-input v-model="form.orgName" placeholder="服务站 / 火化中心" /></el-form-item>
        <el-form-item v-if="!form.id" label="初始密码"><el-input v-model="form.password" placeholder="默认 123456" /></el-form-item>
        <el-form-item v-if="form.id" label="状态">
          <el-switch v-model="form.status" :active-value="1" :inactive-value="0" active-text="正常" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" @click="save">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { userApi, dictApi } from '@/api'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10, keyword: '', roleCode: '', status: null })
const dict = reactive({ roleCode: [] })
const dlg = ref(false)
const form = reactive({ id: null, username: '', realName: '', phone: '', roleCode: 'staff', orgName: '', password: '123456', status: 1, avatar: '' })

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await userApi.list({ ...q, status: q.status ?? undefined })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

function openAdd() {
  Object.assign(form, { id: null, username: '', realName: '', phone: '', roleCode: 'staff', orgName: '安宁宠物告别 · 杭州滨江服务站', password: '123456', status: 1, avatar: '/uploads/seed/avatar/02.jpg' })
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, row)
  dlg.value = true
}

async function save() {
  if (!form.username || form.username.length < 4) return ElMessage.warning('账号至少 4 位')
  if (!/^1\d{10}$/.test(form.phone)) return ElMessage.warning('请填写 11 位手机号')
  if (form.id) await userApi.update(form.id, form)
  else await userApi.add(form)
  ElMessage.success('已保存')
  dlg.value = false
  load()
}

async function reset(row) {
  await ElMessageBox.confirm(`将「${row.realName}」的密码重置为 123456？`, '重置密码', { type: 'warning' })
  await userApi.reset(row.id)
  ElMessage.success('已重置为 123456')
}

async function remove(row) {
  await ElMessageBox.confirm(`确认删除账号「${row.username}」？`, '删除确认', { type: 'warning' })
  await userApi.remove(row.id)
  ElMessage.success('已删除')
  load()
}

onMounted(async () => {
  const d = await dictApi.all()
  dict.roleCode = d.roleCode || []
  load(1)
})
</script>

<style scoped>
.avatar { width: 34px; height: 34px; border-radius: 50%; object-fit: cover; display: block; }
.ok { color: var(--ok); }
.off { color: var(--t3); }
.pager { display: flex; justify-content: flex-end; margin-top: 16px; }
</style>
