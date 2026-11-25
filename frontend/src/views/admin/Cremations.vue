<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-input v-model="q.keyword" placeholder="骨灰编号 / 批次号" clearable @keyup.enter="load(1)" />
        <el-button type="primary" @click="load(1)">查询</el-button>
        <el-button @click="q.keyword = ''; load(1)">重置</el-button>
        <div style="flex:1"></div>
        <el-button type="primary" @click="openAdd">
          <Icon name="flame" :size="14" style="margin-right:5px" />火化登记
        </el-button>
      </div>

      <el-alert v-if="pending.length" type="warning" :closable="false" show-icon style="margin-bottom:14px">
        <template #title>
          有 {{ pending.length }} 个订单已完成接送、等待火化登记：
          <b v-for="p in pending.slice(0, 4)" :key="p.id" class="pend" @click="quickAdd(p)">
            {{ p.petName }}（{{ p.orderNo }}）
          </b>
          <span v-if="pending.length > 4">等</span>
        </template>
      </el-alert>

      <el-table :data="rows" v-loading="loading">
        <el-table-column prop="ashNo" label="骨灰编号" min-width="120">
          <template #default="{ row }">
            <b class="mono">{{ row.ashNo }}</b>
            <el-tag v-if="row.groupCremation" size="small" type="info" round style="margin-left:6px">集体批次</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="宠物" min-width="130">
          <template #default="{ row }">
            <div class="pet">
              <img :src="row.petPhoto" alt="">
              <div><b>{{ row.petName }}</b><small>{{ row.orderNo }}</small></div>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="serviceTypeText" label="服务类型" min-width="100" />
        <el-table-column prop="furnaceNo" label="炉位" min-width="80" />
        <el-table-column label="开始" min-width="140">
          <template #default="{ row }">{{ $fmt(row.startTime) }}</template>
        </el-table-column>
        <el-table-column label="结束" min-width="140">
          <template #default="{ row }">{{ row.endTime ? $fmt(row.endTime) : '进行中' }}</template>
        </el-table-column>
        <el-table-column label="时长" min-width="80" align="right">
          <template #default="{ row }">{{ row.durationMin != null ? row.durationMin + ' 分' : '—' }}</template>
        </el-table-column>
        <el-table-column prop="crematorName" label="火化师" min-width="90" />
        <el-table-column label="过程视频" min-width="120">
          <template #default="{ row }">
            <el-tag v-if="row.videoUrl" type="success" effect="light" round>已上传</el-tag>
            <el-tag v-else-if="row.serviceType === 1" type="danger" effect="light" round>单独火化待补录</el-tag>
            <span v-else class="muted">不提供</span>
          </template>
        </el-table-column>
        <el-table-column label="操作" min-width="200" align="right">
          <template #default="{ row }">
            <el-button v-if="!row.endTime" link type="primary" @click="finish(row)">结束火化</el-button>
            <el-button link type="primary" @click="openVideo(row)">{{ row.videoUrl ? '更换视频' : '上传视频' }}</el-button>
            <el-button link @click="play(row)" :disabled="!row.videoUrl">查看</el-button>
          </template>
        </el-table-column>
      </el-table>

      <div class="pager">
        <el-pagination background layout="total, sizes, prev, pager, next" :total="total"
                       :page-size="q.size" :current-page="q.page" :page-sizes="[10, 20, 50]"
                       @size-change="s => { q.size = s; load(1) }" @current-change="load" />
      </div>
    </div>

    <!-- 登记 -->
    <el-dialog v-model="dlg" title="火化登记" width="560px">
      <el-alert type="info" :closable="false" show-icon style="margin-bottom:14px"
                title="单独火化必须上传过程视频；集体火化不提供骨灰，系统只生成批次号。" />
      <el-form :model="form" label-width="96px">
        <el-form-item label="订单">
          <el-select v-model="form.orderId" placeholder="选择已接送的订单" filterable style="width:100%" @change="onOrder">
            <el-option v-for="o in candidates" :key="o.id"
                       :label="`${o.orderNo} · ${o.petName} · ${o.serviceTypeText}`" :value="o.id" />
          </el-select>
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
          <el-input v-model="form.ashNo" :disabled="groupOrder" :placeholder="groupOrder ? '集体火化自动生成批次号' : '留空自动生成 B-xxxx'" />
        </el-form-item>
        <el-form-item label="过程视频">
          <el-upload :action="UPLOAD_URL" :headers="headers" :show-file-list="false" accept="video/*"
                     :on-success="onVideo" :on-progress="() => uploading = true">
            <el-button :loading="uploading">{{ form.videoUrl ? '已上传，点击更换' : '上传视频' }}</el-button>
          </el-upload>
          <span v-if="form.videoUrl" class="muted" style="margin-left:10px">已就绪</span>
        </el-form-item>
        <el-form-item label="备注">
          <el-input v-model="form.remark" type="textarea" :rows="2" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" @click="save">提交登记</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="videoDlg" title="上传 / 补录过程视频" width="460px">
      <el-upload :action="UPLOAD_URL" :headers="headers" :show-file-list="false" accept="video/*" :on-success="onVideo2">
        <el-button :loading="uploading">选择本地视频（mp4 ≤200MB）</el-button>
      </el-upload>
      <div v-if="videoForm.videoUrl" style="margin-top:14px">
        <video :src="videoForm.videoUrl" controls style="width:100%;border-radius:10px;background:#000"></video>
      </div>
      <template #footer>
        <el-button @click="videoDlg = false">关闭</el-button>
        <el-button type="primary" :disabled="!videoForm.videoUrl" @click="saveVideo">保存</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="playDlg" title="过程视频" width="640px">
      <video v-if="playUrl" :src="playUrl" controls autoplay style="width:100%;border-radius:10px;background:#000"></video>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { cremationApi, orderApi, UPLOAD_URL } from '@/api'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10, keyword: '' })
const pending = ref([])
const candidates = ref([])

const dlg = ref(false)
const uploading = ref(false)
const form = reactive({ orderId: null, furnaceNo: '1 号炉', startTime: '', endTime: '', ashNo: '', videoUrl: '', remark: '' })
const headers = computed(() => ({ Authorization: 'Bearer ' + localStorage.getItem('token') }))
const groupOrder = computed(() => {
  const o = candidates.value.find(x => x.id === form.orderId)
  return o?.serviceType === 2
})

const videoDlg = ref(false)
const videoForm = reactive({ id: null, videoUrl: '' })
const playDlg = ref(false)
const playUrl = ref('')

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await cremationApi.list(q)
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

async function loadPending() {
  const d = await orderApi.list({ page: 1, size: 20, status: 2 })
  pending.value = d.records || []
}

function nowStr() {
  const d = new Date()
  const p = n => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}:00`
}

async function openAdd() {
  const d = await orderApi.list({ page: 1, size: 50, status: 2 })
  candidates.value = d.records || []
  Object.assign(form, { orderId: candidates.value[0]?.id || null, furnaceNo: '1 号炉', startTime: nowStr(), endTime: '', ashNo: '', videoUrl: '', remark: '' })
  dlg.value = true
}

function quickAdd(o) {
  openAdd().then(() => { form.orderId = o.id })
}

function onOrder() {
  form.ashNo = ''
}

function onVideo(res) {
  uploading.value = false
  if (res.code === 200) {
    form.videoUrl = res.data.url
    ElMessage.success('视频已上传')
  }
}

function onVideo2(res) {
  uploading.value = false
  if (res.code === 200) {
    videoForm.videoUrl = res.data.url
    ElMessage.success('视频已上传')
  }
}

async function save() {
  if (!form.orderId) return ElMessage.warning('请选择订单')
  await cremationApi.add({ ...form })
  ElMessage.success('登记成功')
  dlg.value = false
  load(1)
  loadPending()
}

async function finish(row) {
  await ElMessageBox.confirm('确认结束火化？结束后订单进入「已火化」。', '结束火化', { type: 'warning' })
  await cremationApi.finish(row.id, { endTime: nowStr() })
  ElMessage.success('已结束')
  load()
}

function openVideo(row) {
  videoForm.id = row.id
  videoForm.videoUrl = row.videoUrl || ''
  videoDlg.value = true
}

async function saveVideo() {
  await cremationApi.video(videoForm.id, { videoUrl: videoForm.videoUrl })
  ElMessage.success('视频已保存')
  videoDlg.value = false
  load()
}

function play(row) {
  playUrl.value = row.videoUrl
  playDlg.value = true
}

onMounted(() => {
  load(1)
  loadPending()
})
</script>

<style scoped>
.pet { display: flex; align-items: center; gap: 10px; }
.pet img { width: 44px; height: 33px; border-radius: 7px; object-fit: cover; background: var(--brand-l); }
.pet b { display: block; font-size: 13px; font-weight: 600; }
.pet small { color: var(--t3); font-size: 11px; }
.pend { margin-left: 10px; color: var(--brand-d); cursor: pointer; text-decoration: underline; font-weight: 500; }
.pager { display: flex; justify-content: flex-end; margin-top: 16px; }
</style>
