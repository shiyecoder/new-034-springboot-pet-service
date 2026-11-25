<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-select v-model="q.remindType" placeholder="全部类型" clearable>
          <el-option v-for="d in dict.remindType" :key="d.value" :label="d.label" :value="Number(d.value)" />
        </el-select>
        <el-select v-model="q.status" placeholder="全部状态" clearable>
          <el-option label="待发送" :value="0" /><el-option label="已发送" :value="1" />
        </el-select>
        <el-button type="primary" @click="load(1)">查询</el-button>
        <div style="flex:1"></div>
        <el-button @click="scan" :loading="scanning"><Icon name="bell" :size="14" style="margin-right:5px" />立即扫描</el-button>
      </div>

      <el-table :data="rows" v-loading="loading">
        <el-table-column label="类型" min-width="110">
          <template #default="{ row }">
            <el-tag :type="row.remindType === 3 ? 'warning' : row.remindType === 2 ? 'danger' : 'success'" effect="light" round>
              {{ typeText(row.remindType) }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="targetName" label="对象" min-width="100" />
        <el-table-column prop="content" label="提醒内容" min-width="380" show-overflow-tooltip />
        <el-table-column prop="channel" label="渠道" min-width="80" />
        <el-table-column label="提醒日期" min-width="110">
          <template #default="{ row }">{{ $fmtDate(row.remindDate) }}</template>
        </el-table-column>
        <el-table-column label="状态" min-width="90">
          <template #default="{ row }">
            <el-tag :type="row.status === 1 ? 'success' : 'warning'" effect="light" round>
              {{ row.status === 1 ? '已发送' : '待发送' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" min-width="110" align="right">
          <template #default="{ row }">
            <el-button v-if="row.status === 0" link type="primary" @click="send(row)">标记已发送</el-button>
            <span v-else class="muted">已完成</span>
          </template>
        </el-table-column>
      </el-table>

      <div class="pager">
        <el-pagination background layout="total, sizes, prev, pager, next" :total="total"
                       :page-size="q.size" :current-page="q.page" :page-sizes="[10, 20, 50]"
                       @size-change="s => { q.size = s; load(1) }" @current-change="load" />
      </div>
    </div>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { remindApi, dictApi } from '@/api'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const scanning = ref(false)
const q = reactive({ page: 1, size: 10, remindType: null, status: null })
const dict = reactive({ remindType: [] })

function typeText(t) {
  return { 1: '生日提醒', 2: '忌日提醒', 3: '寄存到期' }[t] || ''
}

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await remindApi.list({ ...q, remindType: q.remindType ?? undefined, status: q.status ?? undefined })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

async function scan() {
  scanning.value = true
  try {
    const d = await remindApi.scan()
    ElMessage.success(`扫描完成，新增 ${d.added} 条提醒`)
    load(1)
  } finally {
    scanning.value = false
  }
}

async function send(row) {
  await remindApi.send(row.id)
  ElMessage.success('已标记为已发送')
  load()
}

onMounted(async () => {
  const d = await dictApi.all()
  dict.remindType = d.remindType || []
  load(1)
})
</script>

<style scoped>
.pager { display: flex; justify-content: flex-end; margin-top: 16px; }
</style>
