<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-select v-model="q.status" placeholder="全部在途状态" clearable>
          <el-option label="已接单" :value="1" /><el-option label="已接送" :value="2" /><el-option label="已火化" :value="3" />
        </el-select>
        <el-button type="primary" @click="load(1)">查询</el-button>
        <div style="flex:1"></div>
        <span class="muted">仅显示我负责的订单</span>
      </div>

      <el-table :data="rows" v-loading="loading">
        <el-table-column prop="orderNo" label="订单号" min-width="150" />
        <el-table-column label="宠物" min-width="140">
          <template #default="{ row }">
            <div class="pet">
              <img :src="row.petPhoto" alt="">
              <div><b>{{ row.petName }}</b><small>{{ row.breed || row.species }}</small></div>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="ownerName" label="宠主" min-width="90" />
        <el-table-column prop="ownerPhone" label="联系电话" min-width="120" />
        <el-table-column prop="pickupAddress" label="上门地址" min-width="240" show-overflow-tooltip />
        <el-table-column label="预约时间" min-width="140">
          <template #default="{ row }">{{ $fmt(row.appointTime) }}</template>
        </el-table-column>
        <el-table-column prop="serviceTypeText" label="服务" min-width="100" />
        <el-table-column label="状态" min-width="96">
          <template #default="{ row }">
            <el-tag :type="['warning','primary','primary','','success'][row.status]" effect="light" round>{{ row.statusText }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" min-width="180" align="right">
          <template #default="{ row }">
            <el-button v-if="row.status === 1" link type="primary" @click="pickup(row)">接送登记</el-button>
            <el-button link type="primary" @click="detail(row)">详情</el-button>
          </template>
        </el-table-column>
      </el-table>

      <div class="pager">
        <el-pagination background layout="total, prev, pager, next" :total="total"
                       :page-size="q.size" :current-page="q.page" @current-change="load" />
      </div>
    </div>

    <el-dialog v-model="dlg" title="订单详情" width="520px">
      <template v-if="cur.id">
        <div class="steps">
          <div v-for="(t, i) in cur.timeline" :key="i" class="s" :class="{ done: t.done, now: t.done && i === doneIdx }">
            <span class="dot"><Icon v-if="t.done" name="check" :size="11" /></span>
            <b>{{ t.name }}</b>
            <small>{{ t.time ? $fmt(t.time) : '—' }}</small>
          </div>
        </div>
        <el-descriptions :column="1" border size="small" style="margin-top:16px">
          <el-descriptions-item label="订单号">{{ cur.orderNo }}</el-descriptions-item>
          <el-descriptions-item label="宠物">{{ cur.petName }} · {{ cur.breed }}</el-descriptions-item>
          <el-descriptions-item label="遗物 / 备注">{{ cur.remark || '—' }}</el-descriptions-item>
          <el-descriptions-item label="上门地址">{{ cur.pickupAddress }}</el-descriptions-item>
          <el-descriptions-item label="骨灰编号">{{ cur.ashNo || '待火化' }}</el-descriptions-item>
        </el-descriptions>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { orderApi } from '@/api'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10, scope: 'mine', status: null })
const dlg = ref(false)
const cur = ref({})
const doneIdx = ref(0)

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await orderApi.list({ ...q, status: q.status ?? undefined })
    rows.value = (d.records || []).filter(o => o.status >= 1 && o.status <= 3)
    total.value = rows.value.length
  } finally {
    loading.value = false
  }
}

async function pickup(row) {
  await ElMessageBox.confirm(
    `确认已到达「${row.pickupAddress}」并核对完宠物信息与遗物？`, '接送登记', { type: 'warning' })
  await orderApi.pickup(row.id)
  ElMessage.success('接送登记完成')
  load()
}

async function detail(row) {
  cur.value = await orderApi.detail(row.id)
  const done = (cur.value.timeline || []).filter(t => t.done).length
  doneIdx.value = Math.max(done - 1, 0)
  dlg.value = true
}

onMounted(() => load(1))
</script>

<style scoped>
.pet { display: flex; align-items: center; gap: 10px; }
.pet img { width: 44px; height: 33px; border-radius: 7px; object-fit: cover; background: var(--brand-l); }
.pet b { display: block; font-size: 13px; font-weight: 600; }
.pet small { color: var(--t3); font-size: 11px; }
.pager { display: flex; justify-content: flex-end; margin-top: 16px; }
.steps { display: flex; }
.steps .s { flex: 1; display: flex; flex-direction: column; align-items: center; gap: 5px; position: relative; font-size: 11px; color: var(--t3); text-align: center; }
.steps .s:before { content: ""; position: absolute; top: 9px; left: -50%; width: 100%; height: 2px; background: var(--line); }
.steps .s:first-child:before { display: none; }
.steps .s .dot { width: 20px; height: 20px; border-radius: 50%; background: #fff; border: 2px solid #D9D3C7; display: grid; place-items: center; position: relative; z-index: 1; color: #fff; }
.steps .s.done .dot { background: var(--brand); border-color: var(--brand); }
.steps .s.done:before { background: var(--brand); }
.steps .s.now .dot { box-shadow: 0 0 0 4px rgba(181, 133, 75, .18); }
.steps .s b { font-size: 12px; color: var(--t1); }
</style>
