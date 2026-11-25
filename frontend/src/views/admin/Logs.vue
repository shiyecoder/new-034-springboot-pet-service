<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-select v-model="q.module" placeholder="全部模块" clearable>
          <el-option v-for="m in modules" :key="m" :label="m" :value="m" />
        </el-select>
        <el-input v-model="q.keyword" placeholder="操作描述" clearable @keyup.enter="load(1)" />
        <el-button type="primary" @click="load(1)">查询</el-button>
        <div style="flex:1"></div>
        <span class="muted">仅保留近 30 天</span>
      </div>

      <el-table :data="rows" v-loading="loading">
        <el-table-column label="时间" min-width="150">
          <template #default="{ row }">{{ $fmt(row.createTime) }}</template>
        </el-table-column>
        <el-table-column prop="operatorName" label="操作人" min-width="90" />
        <el-table-column prop="module" label="模块" min-width="100" />
        <el-table-column prop="action" label="操作" min-width="130" />
        <el-table-column label="请求" min-width="260">
          <template #default="{ row }">
            <el-tag size="small" effect="plain" style="margin-right:6px">{{ row.requestMethod }}</el-tag>
            <span class="mono muted">{{ row.requestUri }}</span>
          </template>
        </el-table-column>
        <el-table-column prop="ip" label="IP" min-width="110" />
        <el-table-column label="耗时" min-width="80" align="right">
          <template #default="{ row }">{{ row.costMs }} ms</template>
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
import { logApi } from '@/api'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10, module: '', keyword: '' })
const modules = ['服务订单', '宠物档案', '火化登记', '骨灰寄存', '纪念页', '纪念品', '服务定价', '公告管理', '账号管理', '角色管理', '菜单管理', '提醒管理']

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await logApi.list({ ...q, module: q.module || undefined, keyword: q.keyword || undefined })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

onMounted(() => load(1))
</script>

<style scoped>
.pager { display: flex; justify-content: flex-end; margin-top: 16px; }
</style>
