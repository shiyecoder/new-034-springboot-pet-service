<template>
  <div class="wrap">
    <div class="head">
      <div>
        <h1>我的订单</h1>
        <p>每一次接运、火化与交付都会记录时间，离开页面也能随时回来查看。</p>
      </div>
      <el-button type="primary" @click="$router.push('/portal/booking')">新建预约</el-button>
    </div>

    <div class="tabs">
      <div v-for="t in tabs" :key="t.v" class="tab" :class="{ on: q.status === t.v }" @click="pick(t.v)">
        {{ t.n }}<span v-if="t.v !== ''" class="c num">{{ count(t.v) }}</span>
      </div>
    </div>

    <div v-loading="loading" class="list">
      <div v-for="o in rows" :key="o.id" class="card row" @click="open(o)">
        <img class="ph" :src="o.petPhoto || '/uploads/seed/pet/01.jpg'" :alt="o.petName">
        <div class="mid">
          <div class="l1">
            <b>{{ o.petName }}</b>
            <span class="badge">{{ o.serviceTypeText }}</span>
            <span class="muted">{{ o.breed || o.species }}</span>
          </div>
          <div class="l2">
            <span class="mono">{{ o.orderNo }}</span>
            <span class="sep">·</span>
            <span>上门 {{ $fmt(o.appointTime) }}</span>
          </div>
          <div class="l3" :title="o.pickupAddress">{{ o.pickupAddress }}</div>
        </div>
        <div class="right">
          <span class="price num">{{ $money(o.amount) }}</span>
          <span class="st" :class="'s' + o.status">{{ o.statusText }}</span>
        </div>
        <div class="go"><Icon name="arrow" :size="16" /></div>
      </div>

      <div v-if="!loading && !rows.length" class="empty box">
        这个状态下还没有订单。<br>
        <el-button type="primary" style="margin-top:12px" @click="$router.push('/portal/booking')">去预约</el-button>
      </div>
    </div>

    <div v-if="total > q.size" class="pager">
      <el-pagination background layout="prev, pager, next" :total="total"
                     :page-size="q.size" :current-page="q.page" @current-change="load" />
    </div>
  </div>
</template>

<script setup>
import { onMounted, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import Icon from '@/components/Icon.vue'
import { orderApi } from '@/api'

const router = useRouter()
const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 8, status: '' })
const counts = ref({})

const tabs = [
  { n: '全部', v: '' },
  { n: '待接单', v: 0 },
  { n: '已接单', v: 1 },
  { n: '已接送', v: 2 },
  { n: '已火化', v: 3 },
  { n: '已完成', v: 4 }
]

function count(v) {
  return counts.value[String(v)] ?? 0
}

function pick(v) {
  q.status = v
  load(1)
}

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const p = { page: q.page, size: q.size }
    if (q.status !== '') p.status = q.status
    const d = await orderApi.list(p)
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

async function loadCounts() {
  const all = await orderApi.list({ page: 1, size: 100 })
  const m = {}
  for (const o of all.records || []) m[o.status] = (m[o.status] || 0) + 1
  counts.value = m
}

function open(o) {
  router.push('/portal/orders/' + o.id)
}

onMounted(() => {
  load(1)
  loadCounts()
})
</script>

<style scoped>
.wrap { max-width: 1240px; margin: 0 auto; padding: 34px 24px 0; }
.head { display: flex; align-items: flex-end; gap: 20px; margin-bottom: 20px; }
.head h1 { font-size: 24px; font-weight: 600; letter-spacing: .5px; }
.head p { margin: 6px 0 0; color: var(--t2); font-size: 13px; }
.head .el-button { margin-left: auto; }

.tabs { display: flex; gap: 6px; margin-bottom: 18px; background: #fff; padding: 6px; border-radius: 12px; box-shadow: var(--sh); }
.tab {
  padding: 8px 18px; border-radius: 9px; font-size: 13.5px; color: var(--t2); cursor: pointer;
  display: flex; align-items: center; gap: 6px;
}
.tab:hover { background: #FAF8F4; }
.tab.on { background: var(--brand-l); color: var(--brand-d); font-weight: 600; }
.tab .c { font-size: 11px; background: var(--brand); color: #fff; border-radius: 999px; padding: 0 6px; line-height: 16px; }
.tab.on .c { background: var(--brand-d); }

.list { display: flex; flex-direction: column; gap: 12px; min-height: 100px; }
.row { display: flex; align-items: center; gap: 16px; padding: 14px 18px; cursor: pointer; transition: .15s; }
.row:hover { transform: translateY(-1px); box-shadow: var(--sh2); }
.ph { width: 72px; height: 72px; border-radius: 11px; object-fit: cover; background: var(--brand-l); flex: none; }
.mid { flex: 1; min-width: 0; }
.l1 { display: flex; align-items: center; gap: 8px; margin-bottom: 5px; }
.l1 b { font-size: 15px; }
.badge { font-size: 11.5px; padding: 2px 8px; border-radius: 999px; background: var(--brand-l); color: var(--brand-d); }
.l1 .muted { font-size: 12.5px; }
.l2 { font-size: 12.5px; color: var(--t2); margin-bottom: 3px; }
.l2 .mono { color: var(--t1); }
.sep { margin: 0 6px; color: var(--t3); }
.l3 { font-size: 12.5px; color: var(--t3); overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.right { text-align: right; display: flex; flex-direction: column; align-items: flex-end; gap: 6px; }
.right .price { font-size: 17px; font-weight: 600; color: var(--brand-d); }
.st { font-size: 12px; padding: 3px 10px; border-radius: 999px; }
.s0 { background: #FDF1E3; color: #B9762B; }
.s1 { background: #EDF1F8; color: #4A6B9A; }
.s2 { background: #F2EEF9; color: #6F5C9C; }
.s3 { background: #EAF2EC; color: #4C7E60; }
.s4 { background: #EFEFEC; color: #7A7A72; }
.go { color: var(--t3); margin-left: 4px; }
.box { background: #fff; border-radius: 14px; box-shadow: var(--sh); }
.pager { display: flex; justify-content: center; margin-top: 22px; }
</style>
