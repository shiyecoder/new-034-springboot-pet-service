<template>
  <div>
    <div class="card">
      <div class="card-h"><h2>角色与权限</h2><div class="sp"></div>
        <el-button type="primary" @click="openAdd"><Icon name="plus" :size="14" style="margin-right:4px" />新增角色</el-button>
      </div>
      <el-table :data="rows" v-loading="loading">
        <el-table-column prop="code" label="角色编码" min-width="120" />
        <el-table-column prop="name" label="角色名称" min-width="110" />
        <el-table-column prop="remark" label="职责说明" min-width="300" show-overflow-tooltip />
        <el-table-column prop="userCount" label="账号数" min-width="80" align="right" />
        <el-table-column prop="menuCount" label="已分配菜单" min-width="110" align="right" />
        <el-table-column label="操作" min-width="210" align="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openAssign(row)" :disabled="row.code === 'admin'">分配菜单</el-button>
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="danger" @click="remove(row)" :disabled="row.code === 'admin'">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
      <div class="tip">
        说明：「菜单管理」入口固定隐藏，不可分配给任何业务角色，避免误改系统菜单结构。
      </div>
    </div>

    <el-dialog v-model="dlg" :title="form.id ? '编辑角色' : '新增角色'" width="520px">
      <el-form :model="form" label-width="90px">
        <el-form-item label="角色编码"><el-input v-model="form.code" :disabled="!!form.id" placeholder="如 dispatcher" /></el-form-item>
        <el-form-item label="角色名称"><el-input v-model="form.name" /></el-form-item>
        <el-form-item label="职责说明"><el-input v-model="form.remark" type="textarea" :rows="2" /></el-form-item>
        <el-form-item label="权限点">
          <el-input v-model="form.permissions" type="textarea" :rows="3" placeholder='JSON 数组，如 ["order:accept","pet:view"]' />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" @click="save">保存</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="assignDlg" :title="`为「${assignRole.name}」分配菜单`" width="480px">
      <el-tree ref="treeRef" :data="menuTree" show-checkbox node-key="id" default-expand-all
               :props="{ label: 'name', children: 'children' }" style="max-height:420px;overflow:auto" />
      <template #footer>
        <el-button @click="assignDlg = false">取消</el-button>
        <el-button type="primary" @click="doAssign">保存分配</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { nextTick, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { roleApi } from '@/api'
import { refreshProfile } from '@/store/user'

const rows = ref([])
const loading = ref(false)
const dlg = ref(false)
const form = reactive({ id: null, code: '', name: '', remark: '', permissions: '[]' })

const assignDlg = ref(false)
const assignRole = ref({})
const menuTree = ref([])
const treeRef = ref()

async function load() {
  loading.value = true
  try {
    rows.value = await roleApi.list()
  } finally {
    loading.value = false
  }
}

function openAdd() {
  Object.assign(form, { id: null, code: '', name: '', remark: '', permissions: '[]' })
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, row)
  dlg.value = true
}

async function save() {
  if (!form.code || !form.name) return ElMessage.warning('请填写角色编码与名称')
  try {
    JSON.parse(form.permissions || '[]')
  } catch (e) {
    return ElMessage.warning('权限点必须是合法 JSON 数组')
  }
  if (form.id) await roleApi.update(form.id, form)
  else await roleApi.add(form)
  ElMessage.success('已保存')
  dlg.value = false
  load()
}

async function remove(row) {
  await ElMessageBox.confirm(`确认删除角色「${row.name}」？`, '删除确认', { type: 'warning' })
  await roleApi.remove(row.id)
  ElMessage.success('已删除')
  load()
}

async function openAssign(row) {
  assignRole.value = row
  const [tree, checked] = await Promise.all([roleApi.menuTree(), roleApi.menus(row.id)])
  menuTree.value = tree
  assignDlg.value = true
  await nextTick()
  treeRef.value?.setCheckedKeys(checked, false)
}

async function doAssign() {
  const checked = treeRef.value.getCheckedKeys()
  const half = treeRef.value.getHalfCheckedKeys()
  await roleApi.assign(assignRole.value.id, { menuIds: [...checked, ...half] })
  ElMessage.success('菜单分配已生效')
  assignDlg.value = false
  load()
  // 若改的是当前登录角色，刷新本地菜单
  try { await refreshProfile() } catch (e) {}
}

onMounted(load)
</script>

<style scoped>
.tip { margin-top: 14px; font-size: 12px; color: var(--t3); background: #FAF8F4; border-radius: 8px; padding: 10px 12px; }
</style>
