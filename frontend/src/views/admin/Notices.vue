<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-input v-model="q.keyword" placeholder="公告标题" clearable @keyup.enter="load(1)" />
        <el-select v-model="q.status" placeholder="全部状态" clearable>
          <el-option label="草稿" :value="0" /><el-option label="已发布" :value="1" /><el-option label="已下线" :value="2" />
        </el-select>
        <el-button type="primary" @click="load(1)">查询</el-button>
        <div style="flex:1"></div>
        <el-button v-if="isAdmin" type="primary" @click="openAdd">
          <Icon name="plus" :size="14" style="margin-right:4px" />发布公告
        </el-button>
      </div>

      <el-table :data="rows" v-loading="loading">
        <el-table-column prop="title" label="标题" min-width="260" />
        <el-table-column label="目标角色" min-width="110">
          <template #default="{ row }">{{ roleText(row.targetRole) }}</template>
        </el-table-column>
        <el-table-column label="状态" min-width="90">
          <template #default="{ row }">
            <el-tag :type="row.publishStatus === 1 ? 'success' : row.publishStatus === 0 ? 'info' : 'warning'" effect="light" round>
              {{ statusText(row.publishStatus) }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="发布时间" min-width="150">
          <template #default="{ row }">{{ row.publishAt ? $fmt(row.publishAt) : '—' }}</template>
        </el-table-column>
        <el-table-column label="操作" min-width="170" align="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openView(row)">查看</el-button>
            <template v-if="isAdmin">
              <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
              <el-button link type="danger" @click="remove(row)">删除</el-button>
            </template>
          </template>
        </el-table-column>
      </el-table>

      <div class="pager">
        <el-pagination background layout="total, sizes, prev, pager, next" :total="total"
                       :page-size="q.size" :current-page="q.page" :page-sizes="[10, 20, 50]"
                       @size-change="s => { q.size = s; load(1) }" @current-change="load" />
      </div>
    </div>

    <el-dialog v-model="viewDlg" :title="cur.title" width="620px">
      <div class="meta muted">
        {{ roleText(cur.targetRole) }} · {{ statusText(cur.publishStatus) }} · {{ $fmt(cur.publishAt || cur.createTime) }}
      </div>
      <div class="notice-body">{{ cur.content }}</div>
    </el-dialog>

    <el-dialog v-model="dlg" :title="form.id ? '编辑公告' : '发布公告'" width="620px">
      <el-form :model="form" label-width="80px">
        <el-form-item label="标题"><el-input v-model="form.title" /></el-form-item>
        <el-form-item label="正文">
          <el-input v-model="form.content" type="textarea" :rows="8" placeholder="支持换行，前台按段落展示" />
        </el-form-item>
        <el-form-item label="目标角色">
          <el-select v-model="form.targetRole" clearable placeholder="全体" style="width:220px">
            <el-option label="全体" value="" /><el-option label="宠主" value="owner" />
            <el-option label="服务专员" value="staff" /><el-option label="火化师" value="cremator" />
          </el-select>
        </el-form-item>
        <el-form-item label="状态">
          <el-radio-group v-model="form.publishStatus">
            <el-radio :value="0">存为草稿</el-radio>
            <el-radio :value="1">立即发布</el-radio>
            <el-radio :value="2">已下线</el-radio>
          </el-radio-group>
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
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { noticeApi } from '@/api'
import { userState } from '@/store/user'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10, keyword: '', status: null })
const isAdmin = computed(() => userState.user?.roleCode === 'admin')

const viewDlg = ref(false)
const cur = ref({})
const dlg = ref(false)
const form = reactive({ id: null, title: '', content: '', targetRole: '', publishStatus: 1 })

function statusText(s) {
  return { 0: '草稿', 1: '已发布', 2: '已下线' }[s] || '未知'
}
function roleText(r) {
  return { owner: '宠主', staff: '服务专员', cremator: '火化师' }[r] || '全体'
}

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await noticeApi.list({ ...q, status: q.status ?? undefined })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

function openView(row) {
  cur.value = row
  viewDlg.value = true
}

function openAdd() {
  Object.assign(form, { id: null, title: '', content: '', targetRole: '', publishStatus: 1 })
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, row)
  dlg.value = true
}

async function save() {
  if (!form.title) return ElMessage.warning('请填写标题')
  if (!form.content) return ElMessage.warning('请填写正文')
  if (form.id) await noticeApi.update(form.id, form)
  else await noticeApi.add(form)
  ElMessage.success('已保存')
  dlg.value = false
  load()
}

async function remove(row) {
  await ElMessageBox.confirm(`确认删除「${row.title}」？`, '删除确认', { type: 'warning' })
  await noticeApi.remove(row.id)
  ElMessage.success('已删除')
  load()
}

onMounted(() => load(1))
</script>

<style scoped>
.pager { display: flex; justify-content: flex-end; margin-top: 16px; }
.meta { font-size: 13px; margin-bottom: 14px; }
.notice-body { white-space: pre-wrap; line-height: 1.95; font-size: 15px; color: #3A3A36; }
</style>
