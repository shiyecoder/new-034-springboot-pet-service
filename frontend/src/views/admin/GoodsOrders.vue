<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-select v-model="q.status" placeholder="全部状态" clearable>
          <el-option v-for="d in dict.goodsStatus" :key="d.value" :label="d.label" :value="Number(d.value)" />
        </el-select>
        <el-button type="primary" @click="load(1)">查询</el-button>
        <div style="flex:1"></div>
        <span class="muted">共 {{ total }} 单</span>
      </div>

      <el-table :data="rows" v-loading="loading">
        <el-table-column prop="orderNo" label="订单号" min-width="150" />
        <el-table-column label="纪念品" min-width="190">
          <template #default="{ row }">
            <div class="g">
              <img :src="row.goodsCover" alt="">
              <div><b>{{ row.goodsName }}</b><small>{{ row.category }}</small></div>
            </div>
          </template>
        </el-table-column>
        <el-table-column label="关联宠物" min-width="90">
          <template #default="{ row }">{{ row.petName || '—' }}</template>
        </el-table-column>
        <el-table-column prop="ownerName" label="宠主" min-width="90" />
        <el-table-column prop="quantity" label="数量" min-width="70" align="right" />
        <el-table-column label="金额" min-width="100" align="right">
          <template #default="{ row }"><span class="mono">{{ $money(row.amount) }}</span></template>
        </el-table-column>
        <el-table-column label="定制要求" min-width="160" show-overflow-tooltip>
          <template #default="{ row }">{{ row.remark || '—' }}</template>
        </el-table-column>
        <el-table-column label="下单时间" min-width="140">
          <template #default="{ row }">{{ $fmt(row.createTime) }}</template>
        </el-table-column>
        <el-table-column label="状态" min-width="150">
          <template #default="{ row }">
            <el-select :model-value="row.status" size="small" style="width:110px" @change="v => setStatus(row, v)">
              <el-option v-for="d in dict.goodsStatus" :key="d.value" :label="d.label" :value="Number(d.value)"
                         :disabled="Number(d.value) < row.status" />
            </el-select>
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
import { ElMessage } from 'element-plus'
import { goodsApi, dictApi } from '@/api'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10, status: null })
const dict = reactive({ goodsStatus: [] })

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await goodsApi.orders({ ...q, status: q.status ?? undefined })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

async function setStatus(row, v) {
  await goodsApi.setStatus(row.id, { status: v })
  ElMessage.success('状态已更新')
  load()
}

onMounted(async () => {
  const d = await dictApi.all()
  dict.goodsStatus = d.goodsStatus || []
  load(1)
})
</script>

<style scoped>
.g { display: flex; align-items: center; gap: 10px; }
.g img { width: 48px; height: 36px; border-radius: 7px; object-fit: cover; background: var(--brand-l); }
.g b { display: block; font-size: 13px; font-weight: 600; }
.g small { color: var(--t3); font-size: 12px; }
.pager { display: flex; justify-content: flex-end; margin-top: 16px; }
</style>
