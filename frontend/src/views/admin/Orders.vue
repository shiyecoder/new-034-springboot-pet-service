<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-input v-model="q.keyword" placeholder="订单号" clearable @keyup.enter="load(1)" />
        <el-select v-model="q.serviceType" placeholder="全部服务类型" clearable>
          <el-option v-for="d in dict.serviceType" :key="d.value" :label="d.label" :value="Number(d.value)" />
        </el-select>
        <el-select v-model="q.status" placeholder="全部状态" clearable>
          <el-option v-for="d in dict.orderStatus" :key="d.value" :label="d.label" :value="Number(d.value)" />
        </el-select>
        <el-button type="primary" @click="load(1)">查询</el-button>
        <el-button @click="reset">重置</el-button>
        <div style="flex:1"></div>
        <span class="muted">共 {{ total }} 单</span>
      </div>

      <el-table :data="rows" v-loading="loading" style="width:100%">
        <el-table-column prop="orderNo" label="订单号" min-width="150" />
        <el-table-column label="宠物" min-width="150">
          <template #default="{ row }">
            <div class="pet">
              <img :src="row.petPhoto" alt="">
              <div>
                <b>{{ row.petName }}</b>
                <small>{{ row.breed || row.species }}</small>
              </div>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="ownerName" label="宠主" min-width="90" />
        <el-table-column prop="serviceTypeText" label="服务类型" min-width="100" />
        <el-table-column label="预约时间" min-width="140">
          <template #default="{ row }">{{ $fmt(row.appointTime) }}</template>
        </el-table-column>
        <el-table-column label="金额" min-width="100" align="right">
          <template #default="{ row }"><span class="mono">{{ $money(row.amount) }}</span></template>
        </el-table-column>
        <el-table-column label="状态" min-width="96">
          <template #default="{ row }">
            <el-tag :type="tagType(row.status)" effect="light" round>{{ row.statusText }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="staffName" label="负责专员" min-width="90">
          <template #default="{ row }">{{ row.staffName || '—' }}</template>
        </el-table-column>
        <el-table-column label="操作" min-width="170" align="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openDetail(row)">详情</el-button>
            <el-button v-if="row.status === 0" link type="warning" @click="openAssign(row)">派单</el-button>
            <el-button v-if="row.status === 3" link type="success" @click="complete(row)">完成</el-button>
          </template>
        </el-table-column>
      </el-table>

      <div class="pager">
        <el-pagination background layout="total, sizes, prev, pager, next" :total="total"
                       :page-size="q.size" :current-page="q.page" :page-sizes="[10, 20, 50]"
                       @size-change="s => { q.size = s; load(1) }" @current-change="load" />
      </div>
    </div>

    <!-- 详情抽屉 -->
    <el-drawer v-model="drawer" title="订单详情" size="520px">
      <template v-if="cur.id">
        <div class="steps">
          <div v-for="(t, i) in cur.timeline" :key="i" class="s" :class="{ done: t.done, now: t.done && i === doneIdx }">
            <span class="dot"><Icon v-if="t.done" name="check" :size="11" /></span>
            <b>{{ t.name }}</b>
            <small>{{ t.time ? $fmt(t.time) : '—' }}</small>
          </div>
        </div>

        <el-descriptions :column="1" border size="small" style="margin-top:18px">
          <el-descriptions-item label="订单号">{{ cur.orderNo }}</el-descriptions-item>
          <el-descriptions-item label="宠物">{{ cur.petName }}（{{ cur.species }} · {{ cur.breed }}）</el-descriptions-item>
          <el-descriptions-item label="宠主">{{ cur.ownerName }} · {{ cur.ownerPhone }}</el-descriptions-item>
          <el-descriptions-item label="服务">{{ cur.serviceTypeText }} · {{ $money(cur.amount) }}</el-descriptions-item>
          <el-descriptions-item label="预约时间">{{ $fmt(cur.appointTime) }}</el-descriptions-item>
          <el-descriptions-item label="上门地址">{{ cur.pickupAddress }}</el-descriptions-item>
          <el-descriptions-item label="负责专员">{{ cur.staffName || '尚未派单' }}</el-descriptions-item>
          <el-descriptions-item v-if="cur.ashNo" label="骨灰编号">{{ cur.ashNo }}</el-descriptions-item>
          <el-descriptions-item v-if="cur.storagePosition" label="寄存位">
            {{ cur.storagePosition }} · 到期 {{ $fmtDate(cur.storageExpire) }}
          </el-descriptions-item>
          <el-descriptions-item label="宠主备注">{{ cur.remark || '—' }}</el-descriptions-item>
        </el-descriptions>
        <div v-if="cur.videoUrl" style="margin-top:14px">
          <div class="muted" style="margin-bottom:6px">过程视频</div>
          <video :src="cur.videoUrl" controls style="width:100%;border-radius:10px;background:#000"></video>
        </div>
      </template>
    </el-drawer>

    <!-- 派单 -->
    <el-dialog v-model="assignDlg" title="派单给服务专员" width="420px">
      <el-select v-model="staffId" placeholder="选择专员" style="width:100%">
        <el-option v-for="s in staffs" :key="s.id" :label="`${s.realName} · ${s.orgName || ''}`" :value="s.id" />
      </el-select>
      <template #footer>
        <el-button @click="assignDlg = false">取消</el-button>
        <el-button type="primary" @click="doAssign">确认派单</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { orderApi, userApi, dictApi } from '@/api'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10, keyword: '', status: null, serviceType: null })
const dict = reactive({ serviceType: [], orderStatus: [] })

const drawer = ref(false)
const cur = ref({})
const doneIdx = ref(0)

const assignDlg = ref(false)
const staffs = ref([])
const staffId = ref(null)
const assignRow = ref({})

function tagType(s) {
  return ['warning', 'primary', 'primary', '', 'success'][s] || 'info'
}

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await orderApi.list({ ...q, status: q.status ?? undefined, serviceType: q.serviceType ?? undefined })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

function reset() {
  q.keyword = ''
  q.status = null
  q.serviceType = null
  load(1)
}

async function openDetail(row) {
  cur.value = await orderApi.detail(row.id)
  const done = (cur.value.timeline || []).filter(t => t.done).length
  doneIdx.value = Math.max(done - 1, 0)
  drawer.value = true
}

async function openAssign(row) {
  assignRow.value = row
  staffs.value = await userApi.byRole('staff')
  staffId.value = staffs.value[0]?.id || null
  assignDlg.value = true
}

async function doAssign() {
  if (!staffId.value) return ElMessage.warning('请选择专员')
  await orderApi.assign(assignRow.value.id, { staffId: staffId.value })
  ElMessage.success('已派单')
  assignDlg.value = false
  load()
}

async function complete(row) {
  await ElMessageBox.confirm('确认该订单已完成？（单独火化需已有过程视频）', '确认完成', { type: 'warning' })
  await orderApi.complete(row.id)
  ElMessage.success('订单已完成')
  load()
}

onMounted(async () => {
  const d = await dictApi.all()
  dict.serviceType = d.serviceType || []
  dict.orderStatus = d.orderStatus || []
  load(1)
})
</script>

<style scoped>
.pet { display: flex; align-items: center; gap: 10px; }
.pet img { width: 46px; height: 34px; border-radius: 7px; object-fit: cover; background: var(--brand-l); }
.pet b { display: block; font-weight: 600; font-size: 13px; }
.pet small { color: var(--t3); font-size: 12px; }
.pager { display: flex; justify-content: flex-end; margin-top: 16px; }
.steps { display: flex; }
.steps .s { flex: 1; display: flex; flex-direction: column; align-items: center; gap: 5px; position: relative; font-size: 11px; color: var(--t3); text-align: center; }
.steps .s:before { content: ""; position: absolute; top: 9px; left: -50%; width: 100%; height: 2px; background: var(--line); }
.steps .s:first-child:before { display: none; }
.steps .s .dot { width: 20px; height: 20px; border-radius: 50%; background: #fff; border: 2px solid #D9D3C7; display: grid; place-items: center; position: relative; z-index: 1; color: #fff; }
.steps .s.done .dot { background: var(--brand); border-color: var(--brand); }
.steps .s.done:before { background: var(--brand); }
.steps .s.now .dot { box-shadow: 0 0 0 4px rgba(181, 133, 75, .18); }
.steps .s b { font-size: 12px; font-weight: 600; color: var(--t1); }
.steps .s.now b { color: var(--brand-d); }
</style>
