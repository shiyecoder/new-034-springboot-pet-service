<template>
  <div>
    <div class="grid">
      <div class="left">
        <div class="card">
          <div class="card-h"><h2>待火化订单</h2><div class="sp"></div>
            <el-tag type="warning" effect="light" round>{{ pending.length }} 单等待</el-tag>
          </div>
          <div v-loading="loading">
            <div v-for="o in pending" :key="o.id" class="row">
              <img :src="o.petPhoto" alt="">
              <div class="info">
                <b>{{ o.petName }}</b>
                <span class="muted">{{ o.breed || o.species }} · {{ o.petWeight || '—' }} kg · 宠主 {{ o.ownerName }}</span>
                <span class="muted">{{ o.orderNo }} · {{ o.serviceTypeText }} · 到场 {{ $fmt(o.pickupTime) }}</span>
              </div>
              <div class="op">
                <el-button type="primary" @click="openReg(o)">登记火化</el-button>
              </div>
            </div>
            <div v-if="!pending.length" class="empty">暂无待火化订单</div>
          </div>
        </div>

        <div class="card" style="margin-top:16px">
          <div class="card-h"><h2>今日已登记</h2><div class="sp"></div>
            <router-link to="/cremation-records" class="muted" style="font-size:13px">全部记录 ›</router-link>
          </div>
          <el-table :data="todayRows" size="small">
            <el-table-column prop="ashNo" label="编号" min-width="100">
              <template #default="{ row }"><b class="mono">{{ row.ashNo }}</b></template>
            </el-table-column>
            <el-table-column prop="petName" label="宠物" min-width="90" />
            <el-table-column label="开始" min-width="120">
              <template #default="{ row }">{{ $fmtTime(row.startTime) }}</template>
            </el-table-column>
            <el-table-column label="结束" min-width="120">
              <template #default="{ row }">{{ row.endTime ? $fmtTime(row.endTime) : '进行中' }}</template>
            </el-table-column>
            <el-table-column label="视频" min-width="90">
              <template #default="{ row }">
                <el-tag v-if="row.videoUrl" size="small" type="success" effect="light" round>已上传</el-tag>
                <el-tag v-else size="small" type="danger" effect="light" round>待补录</el-tag>
              </template>
            </el-table-column>
            <el-table-column label="操作" min-width="80" align="right">
              <template #default="{ row }">
                <el-button v-if="!row.endTime" link type="primary" @click="finish(row)">结束</el-button>
              </template>
            </el-table-column>
          </el-table>
          <div v-if="!todayRows.length" class="empty" style="padding:24px 0">今天还没有火化记录</div>
        </div>
      </div>

      <aside>
        <div class="dark-card">
          <div class="dt">下一个骨灰编号</div>
          <div class="ash num">{{ nextAsh }}</div>
          <p class="hint">B + 4 位流水，与火化记录一一对应，全库唯一</p>
          <div class="divider"></div>
          <div class="stat-row">
            <div><b class="num">{{ pending.length }}</b><span>待火化</span></div>
            <div><b class="num">{{ todayRows.length }}</b><span>今日登记</span></div>
            <div><b class="num">{{ noVideo }}</b><span>待补视频</span></div>
          </div>
        </div>

        <div class="card" style="margin-top:16px">
          <div class="card-h"><h2>操作提示</h2></div>
          <ul class="tips">
            <li>单独火化必须上传过程视频，否则订单无法完成</li>
            <li>集体火化不提供骨灰，系统只生成批次号</li>
            <li>编号一旦使用不可重复，重号会被拦截</li>
            <li>结束火化后订单自动进入「已火化」</li>
          </ul>
        </div>
      </aside>
    </div>

    <el-dialog v-model="dlg" title="火化登记" width="560px">
      <el-alert v-if="groupCremation" type="info" :closable="false" show-icon style="margin-bottom:14px"
                title="集体火化不提供骨灰，骨灰编号将自动生成为批次号。" />
      <el-form :model="form" label-width="96px">
        <el-form-item label="订单">
          <div class="ord">
            <b>{{ form.orderNo }}</b>
            <span class="muted">{{ form.petName }} · {{ form.serviceType }}</span>
          </div>
        </el-form-item>
        <el-form-item label="炉位">
          <el-select v-model="form.furnaceNo" style="width:100%">
            <el-option label="1 号炉" value="1 号炉" /><el-option label="2 号炉" value="2 号炉" />
          </el-select>
        </el-form-item>
        <div style="display:grid;grid-template-columns:1fr 1fr;gap:0 12px">
          <el-form-item label="开始时间">
            <el-date-picker v-model="form.startTime" type="datetime" value-format="YYYY-MM-DD HH:mm:ss" style="width:100%" />
          </el-form-item>
          <el-form-item label="结束时间">
            <el-date-picker v-model="form.endTime" type="datetime" value-format="YYYY-MM-DD HH:mm:ss" style="width:100%" />
          </el-form-item>
        </div>
        <el-form-item label="骨灰编号">
          <el-input v-model="form.ashNo" :disabled="groupCremation" :placeholder="groupCremation ? '自动生成批次号' : nextAsh" />
        </el-form-item>
        <el-form-item label="过程视频">
          <el-upload :action="UPLOAD_URL" :headers="headers" :show-file-list="false" accept="video/*"
                     :on-success="onVideo" :on-progress="() => uploading = true">
            <el-button :loading="uploading">{{ form.videoUrl ? '已上传，点击更换' : '上传视频（单独火化必填）' }}</el-button>
          </el-upload>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" @click="save">提交登记</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { orderApi, cremationApi, statApi, UPLOAD_URL } from '@/api'

const pending = ref([])
const todayRows = ref([])
const loading = ref(false)
const noVideo = ref(0)
const dlg = ref(false)
const uploading = ref(false)
const headers = computed(() => ({ Authorization: 'Bearer ' + localStorage.getItem('token') }))
const form = reactive({ orderId: null, orderNo: '', petName: '', serviceType: '', serviceTypeId: null, furnaceNo: '1 号炉', startTime: '', endTime: '', ashNo: '', videoUrl: '' })
const groupCremation = computed(() => form.serviceTypeId === 2)
const nextAsh = ref('B-0000')

function nowStr() {
  const d = new Date()
  const p = n => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}:00`
}

async function load() {
  loading.value = true
  try {
    const [p, c, w] = await Promise.all([
      orderApi.list({ page: 1, size: 20, status: 2, scope: 'pending' }),
      cremationApi.list({ page: 1, size: 50 }),
      statApi.workbench()
    ])
    pending.value = p.records || []
    const today = new Date().toISOString().slice(0, 10)
    todayRows.value = (c.records || []).filter(r => (r.startTime || '').startsWith(today))
    noVideo.value = w.noVideo || 0
    nextAsh.value = w.lastAshNo ? incAsh(w.lastAshNo) : 'B-0001'
  } finally {
    loading.value = false
  }
}

function incAsh(last) {
  const m = /^B-(\d+)$/.exec(last)
  if (!m) return 'B-0001'
  return 'B-' + String(Number(m[1]) + 1).padStart(4, '0')
}

function openReg(o) {
  Object.assign(form, {
    orderId: o.id, orderNo: o.orderNo, petName: o.petName,
    serviceType: o.serviceTypeText, serviceTypeId: o.serviceType,
    furnaceNo: '1 号炉', startTime: nowStr(), endTime: '', ashNo: '', videoUrl: ''
  })
  dlg.value = true
}

function onVideo(res) {
  uploading.value = false
  if (res.code === 200) {
    form.videoUrl = res.data.url
    ElMessage.success('视频已上传')
  }
}

async function save() {
  await cremationApi.add({
    orderId: form.orderId, furnaceNo: form.furnaceNo, startTime: form.startTime,
    endTime: form.endTime, ashNo: form.ashNo, videoUrl: form.videoUrl
  })
  ElMessage.success('登记完成')
  dlg.value = false
  load()
}

async function finish(row) {
  await cremationApi.finish(row.id, { endTime: nowStr() })
  ElMessage.success('已结束火化')
  load()
}

onMounted(load)
</script>

<style scoped>
.grid { display: grid; grid-template-columns: 1.45fr 1fr; gap: 16px; align-items: start; }
.row { display: flex; align-items: center; gap: 14px; padding: 14px 0; border-bottom: 1px solid #EFEAE1; }
.row:last-child { border-bottom: none; }
.row img { width: 56px; height: 42px; border-radius: 8px; object-fit: cover; background: var(--brand-l); }
.row .info { flex: 1; min-width: 0; }
.row .info b { display: block; font-size: 15px; }
.row .info span { display: block; font-size: 12px; }
.dark-card { background: #262C2B; color: #E9EFEC; border-radius: 14px; padding: 20px; }
.dark-card .dt { font-size: 13px; color: #A9BDB7; }
.ash { font-size: 34px; font-weight: 600; letter-spacing: 2px; color: #D8B98C; line-height: 1.3; }
.hint { font-size: 12px; color: #A9BDB7; margin: 4px 0 0; }
.divider { border-top: 1px solid rgba(255, 255, 255, .12); margin: 16px 0 14px; }
.stat-row { display: flex; gap: 22px; }
.stat-row b { display: block; font-size: 20px; }
.stat-row span { font-size: 11px; color: #A9BDB7; }
.tips { margin: 0; padding-left: 18px; color: var(--t2); font-size: 13px; line-height: 2; }
.ord b { display: block; }
.ord span { font-size: 12px; }
</style>
