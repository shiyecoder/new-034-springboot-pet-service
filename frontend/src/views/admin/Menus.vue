<template>
  <div>
    <div class="card">
      <div class="card-h"><h2>菜单结构</h2><div class="sp"></div>
        <el-button type="primary" @click="openAdd(null)"><Icon name="plus" :size="14" style="margin-right:4px" />新增顶级菜单</el-button>
      </div>
      <el-table :data="rows" v-loading="loading" row-key="id" default-expand-all
                :tree-props="{ children: 'children' }">
        <el-table-column prop="name" label="菜单名称" min-width="220" />
        <el-table-column prop="path" label="路由" min-width="180">
          <template #default="{ row }"><span class="mono muted">{{ row.path || '—' }}</span></template>
        </el-table-column>
        <el-table-column prop="icon" label="图标" min-width="110">
          <template #default="{ row }">
            <span class="ic"><Icon :name="row.icon" :size="15" /> {{ row.icon }}</span>
          </template>
        </el-table-column>
        <el-table-column prop="sort" label="排序" min-width="70" align="right" />
        <el-table-column label="可见" min-width="90">
          <template #default="{ row }">
            <el-tag :type="row.visible === 1 ? 'success' : 'info'" effect="light" round>
              {{ row.visible === 1 ? '显示' : '隐藏' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" min-width="200" align="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openAdd(row)">新增子菜单</el-button>
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="danger" @click="remove(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
      <div class="tip">「菜单管理」自身 visible=0，不出现在侧边栏，也不允许分配给其它角色；只有管理员直接访问本页可维护。</div>
    </div>

    <el-dialog v-model="dlg" :title="form.id ? '编辑菜单' : '新增菜单'" width="480px">
      <el-form :model="form" label-width="80px">
        <el-form-item label="上级菜单">
          <el-select v-model="form.parentId" style="width:100%">
            <el-option label="顶级菜单" :value="0" />
            <el-option v-for="m in flat" :key="m.id" :label="m.name" :value="m.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="名称"><el-input v-model="form.name" /></el-form-item>
        <el-form-item label="路由"><el-input v-model="form.path" placeholder="/orders" /></el-form-item>
        <el-form-item label="图标">
          <el-select v-model="form.icon" style="width:100%">
            <el-option v-for="i in icons" :key="i" :label="i" :value="i" />
          </el-select>
        </el-form-item>
        <el-form-item label="排序"><el-input-number v-model="form.sort" :min="1" :max="999" /></el-form-item>
        <el-form-item label="可见"><el-switch v-model="form.visible" :active-value="1" :inactive-value="0" active-text="显示" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" @click="save">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { menuApi } from '@/api'
import { refreshProfile } from '@/store/user'

const rows = ref([])
const loading = ref(false)
const dlg = ref(false)
const form = reactive({ id: null, parentId: 0, name: '', path: '', icon: 'box', sort: 99, visible: 1 })
const icons = ['chart', 'box', 'file', 'paw', 'flame', 'urn', 'heart', 'gift', 'shield', 'bell', 'user', 'log', 'menu', 'truck', 'clock']

const flat = computed(() => {
  const out = []
  const walk = list => list.forEach(m => { out.push(m); if (m.children?.length) walk(m.children) })
  walk(rows.value)
  return out
})

async function load() {
  loading.value = true
  try {
    rows.value = await menuApi.tree()
  } finally {
    loading.value = false
  }
}

function openAdd(row) {
  Object.assign(form, { id: null, parentId: row ? row.id : 0, name: '', path: '', icon: 'box', sort: 99, visible: 1 })
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, { ...row })
  dlg.value = true
}

async function save() {
  if (!form.name) return ElMessage.warning('请填写菜单名称')
  if (form.id) await menuApi.update(form.id, form)
  else await menuApi.add(form)
  ElMessage.success('已保存')
  dlg.value = false
  load()
  try { await refreshProfile() } catch (e) {}
}

async function remove(row) {
  await ElMessageBox.confirm(`确认删除菜单「${row.name}」？`, '删除确认', { type: 'warning' })
  await menuApi.remove(row.id)
  ElMessage.success('已删除')
  load()
}

onMounted(load)
</script>

<style scoped>
.ic { display: inline-flex; align-items: center; gap: 6px; color: var(--t2); font-size: 12px; }
.tip { margin-top: 14px; font-size: 12px; color: var(--t3); background: #FAF8F4; border-radius: 8px; padding: 10px 12px; }
</style>
