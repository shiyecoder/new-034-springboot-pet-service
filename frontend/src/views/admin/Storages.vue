<template>
  <div>
    <div class="expiring" v-if="expiring.length">
      <div class="eh"><Icon name="bell" :size="16" /><b>{{ expiring.length }} 个寄存位即将到期</b><span class="muted">到期前 30 天提醒，逾期 90 天按无主处理（需两次通知）</span></div>
      <div class="elist">
        <span v-for="s in expiring.slice(0, 6)" :key="s.id" class="eitem">
          {{ s.petName }} · {{ s.position }} · 剩 {{ s.daysLeft }} 天
        </span>
      </div>
    </div>

    <div class="card">
      <div class="filters">
        <el-input v-model="q.keyword" placeholder="寄存单号 / 寄存位" clearable @keyup.enter="load(1)" />
        <el-select v-model="q.status" placeholder="全部状态" clearable>
          <el-option v-for="d in dict.storageStatus" :key="d.value" :label="d.label" :value="Number(d.value)" />
        </el-select>
        <el-button type="primary" @click="load(1)">查询</el-button>
        <el-button @click="reset">重置</el-button>
        <div style="flex:1"></div>
        <el-button type="primary" @click="openAdd">
          <Icon name="urn" :size="14" style="margin-right:5px" />办理寄存
        </el-button>
      </div>

      <el-table :data="rows" v-loading="loading">
        <el-table-column prop="storageNo" label="寄存单号" min-width="110" />
        <el-table-column prop="ashNo" label="骨灰编号" min-width="110">
          <template #default="{ row }"><span class="mono">{{ row.ashNo }}</span></template>
        </el-table-column>
        <el-table-column label="宠物" min-width="120">
          <template #default="{ row }">
            <div class="pet">
              <img :src="row.petPhoto" alt="">
              <div><b>{{ row.petName }}</b><small>{{ row.orderNo }}</small></div>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="ownerName" label="宠主" min-width="90" />
        <el-table-column prop="position" label="寄存位" min-width="90" />
        <el-table-column label="开始" min-width="110">
          <template #default="{ row }">{{ $fmtDate(row.startDate) }}</template>
        </el-table-column>
        <el-table-column label="到期" min-width="140">
          <template #default="{ row }">
            <div>{{ $fmtDate(row.expireDate) }}</div>
            <small v-if="row.status === 1" :class="row.daysLeft < 0 ? 'red' : row.daysLeft <= 30 ? 'orange' : 'muted'">
              {{ row.daysLeft < 0 ? `逾期 ${-row.daysLeft} 天` : `剩 ${row.daysLeft} 天` }}
            </small>
          </template>
        </el-table-column>
        <el-table-column label="费用" min-width="90" align="right">
          <template #default="{ row }"><span class="mono">{{ $money(row.fee) }}</span></template>
        </el-table-column>
        <el-table-column label="状态" min-width="90">
          <template #default="{ row }">
            <el-tag :type="row.status === 1 ? 'success' : row.status === 2 ? 'info' : 'danger'" effect="light" round>
              {{ statusText(row.status) }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" min-width="170" align="right">
          <template #default="{ row }">
            <el-button v-if="row.status === 1" link type="primary" @click="openRenew(row)">续费</el-button>
            <el-button v-if="row.status === 1" link type="success" @click="take(row)">取走</el-button>
            <el-button link @click="openRecord(row)">记录</el-button>
          </template>
        </el-table-column>
      </el-table>

      <div class="pager">
        <el-pagination background layout="total, sizes, prev, pager, next" :total="total"
                       :page-size="q.size" :current-page="q.page" :page-sizes="[10, 20, 50]"
                       @size-change="s => { q.size = s; load(1) }" @current-change="load" />
      </div>
    </div>

    <el-dialog v-model="dlg" title="办理骨灰寄存" width="500px">
      <el-alert type="info" :closable="false" show-icon style="margin-bottom:14px"
                title="只有单独火化才有骨灰可寄存；寄存位在寄存中状态下唯一。" />
      <el-form :model="form" label-width="90px">
        <el-form-item label="火化记录">
          <el-select v-model="form.cremationId" placeholder="选择火化记录" filterable style="width:100%">
            <el-option v-for="c in candidates" :key="c.id"
                       :label="`${c.ashNo} · ${c.petName} · ${c.serviceTypeText}`" :value="c.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="寄存位"><el-input v-model="form.position" placeholder="如 A-03-02" /></el-form-item>
        <el-form-item label="寄存月数">
          <el-input-number v-model="form.months" :min="1" :max="120" style="width:100%" />
        </el-form-item>
        <el-form-item label="费用">
          <span class="fee">¥{{ (80 * (form.months || 1)).toFixed(2) }}</span>
          <span class="muted" style="margin-left:8px">按 80 元/月</span>
        </el-form-item>
        <el-form-item label="备注"><el-input v-model="form.remark" type="textarea" :rows="2" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" @click="save">确认办理</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="renewDlg" title="寄存续费" width="420px">
      <p class="muted" style="margin-top:0">
        {{ renewRow.petName }} · {{ renewRow.position }} · 当前到期 {{ $fmtDate(renewRow.expireDate) }}
      </p>
      <el-form label-width="90px">
        <el-form-item label="续费月数">
          <el-input-number v-model="months" :min="1" :max="120" style="width:100%" />
        </el-form-item>
        <el-form-item label="续费金额"><span class="fee">¥{{ (80 * (months || 1)).toFixed(2) }}</span></el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="renewDlg = false">取消</el-button>
        <el-button type="primary" @click="doRenew">确认续费</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="recDlg" title="寄存记录" width="520px">
      <el-descriptions :column="1" border size="small">
        <el-descriptions-item label="寄存单号">{{ rec.storageNo }}</el-descriptions-item>
        <el-descriptions-item label="骨灰编号">{{ rec.ashNo }}</el-descriptions-item>
        <el-descriptions-item label="宠物">{{ rec.petName }} · 宠主 {{ rec.ownerName }}</el-descriptions-item>
        <el-descriptions-item label="寄存位">{{ rec.position }}</el-descriptions-item>
        <el-descriptions-item label="寄存期">{{ $fmtDate(rec.startDate) }} ~ {{ $fmtDate(rec.expireDate) }}</el-descriptions-item>
        <el-descriptions-item label="费用">{{ $money(rec.fee) }}</el-descriptions-item>
        <el-descriptions-item label="已提醒次数">{{ rec.remindCount || 0 }} 次</el-descriptions-item>
        <el-descriptions-item label="备注">{{ rec.remark || '—' }}</el-descriptions-item>
      </el-descriptions>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { storageApi, cremationApi, dictApi } from '@/api'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10, keyword: '', status: null })
const dict = reactive({ storageStatus: [] })
const expiring = ref([])
const candidates = ref([])

const dlg = ref(false)
const form = reactive({ cremationId: null, position: '', months: 12, remark: '' })
const renewDlg = ref(false)
const renewRow = ref({})
const months = ref(12)
const recDlg = ref(false)
const rec = ref({})

function statusText(s) {
  return { 1: '寄存中', 2: '已取走', 3: '已到期' }[s] || '未知'
}

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await storageApi.list({ ...q, status: q.status ?? undefined })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

function reset() {
  q.keyword = ''
  q.status = null
  load(1)
}

async function openAdd() {
  const d = await cremationApi.list({ page: 1, size: 100 })
  candidates.value = (d.records || []).filter(c => !c.groupCremation)
  Object.assign(form, { cremationId: candidates.value[0]?.id || null, position: '', months: 12, remark: '' })
  dlg.value = true
}

async function save() {
  if (!form.cremationId) return ElMessage.warning('请选择火化记录')
  if (!form.position) return ElMessage.warning('请填写寄存位')
  await storageApi.add({ ...form })
  ElMessage.success('已办理寄存')
  dlg.value = false
  load(1)
  loadExpiring()
}

function openRenew(row) {
  renewRow.value = row
  months.value = 12
  renewDlg.value = true
}

async function doRenew() {
  await storageApi.renew(renewRow.value.id, { months: months.value })
  ElMessage.success('续费成功')
  renewDlg.value = false
  load()
  loadExpiring()
}

async function take(row) {
  await ElMessageBox.confirm(`确认「${row.petName}」的骨灰已被取走？`, '骨灰取走', { type: 'warning' })
  await storageApi.take(row.id)
  ElMessage.success('已登记取走')
  load()
}

function openRecord(row) {
  rec.value = row
  recDlg.value = true
}

async function loadExpiring() {
  expiring.value = await storageApi.expiring(30)
}

onMounted(async () => {
  const d = await dictApi.all()
  dict.storageStatus = d.storageStatus || []
  load(1)
  loadExpiring()
})
</script>

<style scoped>
.expiring { background: #FBF7F0; border: 1px solid #EFE3D2; border-radius: 14px; padding: 14px 18px; margin-bottom: 16px; }
.eh { display: flex; align-items: center; gap: 8px; color: var(--warn); font-size: 14px; margin-bottom: 8px; }
.eh b { color: var(--t1); }
.eh .muted { font-size: 12px; }
.elist { display: flex; flex-wrap: wrap; gap: 8px; }
.eitem { font-size: 12px; background: #fff; border: 1px solid var(--line); border-radius: 999px; padding: 3px 10px; color: var(--t2); }
.pet { display: flex; align-items: center; gap: 10px; }
.pet img { width: 44px; height: 33px; border-radius: 7px; object-fit: cover; background: var(--brand-l); }
.pet b { display: block; font-size: 13px; font-weight: 600; }
.pet small { color: var(--t3); font-size: 11px; }
.red { color: var(--danger); }
.orange { color: var(--warn); }
.pager { display: flex; justify-content: flex-end; margin-top: 16px; }
.fee { font-size: 20px; font-weight: 600; color: var(--brand-d); }
</style>
