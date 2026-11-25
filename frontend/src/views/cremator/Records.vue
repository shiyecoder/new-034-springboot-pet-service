<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-input v-model="q.keyword" placeholder="骨灰编号" clearable @keyup.enter="load(1)" />
        <el-input v-model="q.ashNo" placeholder="精确编号" clearable style="width:150px" @keyup.enter="load(1)" />
        <el-button type="primary" @click="load(1)">查询</el-button>
        <div style="flex:1"></div>
        <span class="muted">共 {{ total }} 条记录</span>
      </div>

      <el-table :data="rows" v-loading="loading">
        <el-table-column prop="ashNo" label="骨灰编号" min-width="120">
          <template #default="{ row }"><b class="mono">{{ row.ashNo }}</b></template>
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
        <el-table-column label="视频" min-width="110">
          <template #default="{ row }">
            <el-button v-if="row.videoUrl" link type="primary" @click="play(row)">查看视频</el-button>
            <el-tag v-else-if="row.serviceType === 1" type="danger" effect="light" round>待补录</el-tag>
            <span v-else class="muted">不提供</span>
          </template>
        </el-table-column>
      </el-table>

      <div class="pager">
        <el-pagination background layout="total, prev, pager, next" :total="total"
                       :page-size="q.size" :current-page="q.page" @current-change="load" />
      </div>
    </div>

    <el-dialog v-model="dlg" title="过程视频" width="640px">
      <video v-if="url" :src="url" controls autoplay style="width:100%;border-radius:10px;background:#000"></video>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { cremationApi } from '@/api'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10, keyword: '', ashNo: '' })
const dlg = ref(false)
const url = ref('')

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await cremationApi.list({ ...q, ashNo: q.ashNo || undefined })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

function play(row) {
  url.value = row.videoUrl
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
</style>
