<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-input v-model="q.keyword" placeholder="纪念页标题" clearable @keyup.enter="load(1)" />
        <el-select v-model="q.visibility" placeholder="全部可见性" clearable>
          <el-option label="公开" :value="1" /><el-option label="私密" :value="0" />
        </el-select>
        <el-button type="primary" @click="load(1)">查询</el-button>
        <el-button @click="q.keyword = ''; q.visibility = null; load(1)">重置</el-button>
        <div style="flex:1"></div>
        <span class="muted">共 {{ total }} 个纪念页</span>
      </div>

      <el-table :data="rows" v-loading="loading">
        <el-table-column label="封面" width="80">
          <template #default="{ row }"><img class="thumb" :src="row.cover" alt=""></template>
        </el-table-column>
        <el-table-column prop="title" label="标题" min-width="150" />
        <el-table-column label="宠物" min-width="120">
          <template #default="{ row }">{{ row.petName }} · {{ row.breed || row.species }}</template>
        </el-table-column>
        <el-table-column prop="ownerName" label="宠主" min-width="90" />
        <el-table-column label="陪伴时长" min-width="110">
          <template #default="{ row }">{{ row.companionText || '—' }}</template>
        </el-table-column>
        <el-table-column label="照片" min-width="70" align="center">
          <template #default="{ row }">{{ (row.photos || []).length }} 张</template>
        </el-table-column>
        <el-table-column label="访问量" min-width="80" align="right">
          <template #default="{ row }"><span class="mono">{{ row.viewCount }}</span></template>
        </el-table-column>
        <el-table-column label="可见性" min-width="90">
          <template #default="{ row }">
            <el-tag :type="row.visibility === 1 ? 'success' : 'info'" effect="light" round>
              {{ row.visibility === 1 ? '公开' : '私密' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="创建时间" min-width="140">
          <template #default="{ row }">{{ $fmt(row.createTime) }}</template>
        </el-table-column>
        <el-table-column label="操作" min-width="140" align="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="open(row)">查看</el-button>
            <el-button link type="warning" @click="toggle(row)">{{ row.visibility === 1 ? '设为私密' : '设为公开' }}</el-button>
          </template>
        </el-table-column>
      </el-table>

      <div class="pager">
        <el-pagination background layout="total, sizes, prev, pager, next" :total="total"
                       :page-size="q.size" :current-page="q.page" :page-sizes="[10, 20, 50]"
                       @size-change="s => { q.size = s; load(1) }" @current-change="load" />
      </div>
    </div>

    <el-dialog v-model="dlg" title="纪念页预览" width="680px">
      <div v-if="cur.id">
        <div class="head">
          <img :src="cur.petPhoto" class="avatar" alt="">
          <div>
            <h3>{{ cur.petName }}</h3>
            <p class="muted">{{ cur.species }} · {{ cur.breed }} · {{ $fmtDate(cur.birthDate) }} — {{ $fmtDate(cur.passDate) }}</p>
            <p class="muted">陪伴 {{ cur.companionText }} · 访问 {{ cur.viewCount }} 次 · 宠主 {{ cur.ownerName }}</p>
          </div>
        </div>
        <div class="msg">{{ cur.message }}</div>
        <div class="gal">
          <img v-for="(p, i) in cur.photos" :key="i" :src="p" alt="">
        </div>
      </div>
    </el-dialog>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { memorialApi } from '@/api'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10, keyword: '', visibility: null })
const dlg = ref(false)
const cur = ref({})

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await memorialApi.list({ ...q, visibility: q.visibility ?? undefined })
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

async function open(row) {
  cur.value = await memorialApi.detail(row.id)
  dlg.value = true
}

async function toggle(row) {
  await memorialApi.update(row.id, { visibility: row.visibility === 1 ? 0 : 1 })
  ElMessage.success('已更新可见性')
  load()
}

onMounted(() => load(1))
</script>

<style scoped>
.thumb { width: 56px; height: 42px; border-radius: 7px; object-fit: cover; display: block; background: var(--brand-l); }
.pager { display: flex; justify-content: flex-end; margin-top: 16px; }
.head { display: flex; gap: 16px; align-items: center; margin-bottom: 16px; }
.head .avatar { width: 76px; height: 76px; border-radius: 14px; object-fit: cover; }
.head h3 { font-size: 20px; font-weight: 600; }
.head p { margin: 2px 0 0; font-size: 13px; }
.msg { background: #FBF7F0; border-left: 3px solid var(--pink); border-radius: 8px; padding: 14px 16px; font-size: 15px; line-height: 1.95; margin-bottom: 16px; }
.gal { display: grid; grid-template-columns: repeat(4, 1fr); gap: 10px; }
.gal img { width: 100%; aspect-ratio: 1; object-fit: cover; border-radius: 10px; }
</style>
