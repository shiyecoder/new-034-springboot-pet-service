<template>
  <div>
    <div class="kpis">
      <div class="stat"><div class="k">待接单</div><div class="v num">{{ pool.length }}</div><div class="d">需 30 分钟内响应</div></div>
      <div class="stat g"><div class="k">我的在途</div><div class="v num">{{ mine }}</div><div class="d">接单 / 接送 / 已火化</div></div>
      <div class="stat b"><div class="k">今日完成</div><div class="v num">{{ todayDone }}</div><div class="d">含已完成订单</div></div>
      <div class="stat p"><div class="k">平均响应</div><div class="v">11<span style="font-size:14px"> 分钟</span></div><div class="d">目标 30 分钟内</div></div>
    </div>

    <div class="list" v-loading="loading">
      <div v-for="o in pool" :key="o.id" class="job" :class="{ urgent: waitMin(o) > 15 }">
        <img class="pic" :src="o.petPhoto" alt="">
        <div class="info">
          <h3>
            {{ o.petName }} · {{ o.breed || o.species }}
            <el-tag v-if="waitMin(o) > 15" type="danger" effect="light" round style="margin-left:8px">
              已等待 {{ waitMin(o) }} 分钟
            </el-tag>
          </h3>
          <p class="no">订单号 {{ o.orderNo }}</p>
          <p>{{ o.serviceTypeText }} · 预约 {{ $fmt(o.appointTime) }} · ￥{{ o.amount }}</p>
          <p class="muted">{{ o.pickupAddress }}</p>
          <p class="muted">宠主 {{ o.ownerName }} · {{ o.ownerPhone }}<span v-if="o.remark"> · 备注：{{ o.remark }}</span></p>
        </div>
        <div class="right">
          <div class="cd num" :class="{ hot: waitMin(o) > 15 }">{{ leftText(o) }}</div>
          <div class="muted" style="font-size:12px;margin-bottom:8px">响应倒计时</div>
          <el-button type="primary" @click="accept(o)">立即接单</el-button>
        </div>
      </div>
      <div v-if="!loading && !pool.length" class="empty">当前没有待接单的订单，喝口水吧</div>
    </div>
  </div>
</template>

<script setup>
import { onMounted, onUnmounted, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { orderApi, statApi } from '@/api'

const pool = ref([])
const loading = ref(false)
const mine = ref(0)
const todayDone = ref(0)
let timer = null

function waitMin(o) {
  if (!o.createTime) return 0
  return Math.max(0, Math.floor((Date.now() - new Date(o.createTime.replace(' ', 'T')).getTime()) / 60000))
}

function leftText(o) {
  const left = 30 - waitMin(o)
  return left > 0 ? String(left).padStart(2, '0') + ' 分钟内' : '已超时'
}

async function load() {
  loading.value = true
  try {
    const [p, w] = await Promise.all([
      orderApi.list({ page: 1, size: 20, status: 0 }),
      statApi.workbench()
    ])
    pool.value = p.records || []
    mine.value = w.inTransit || 0
    todayDone.value = w.todayDone || 0
  } finally {
    loading.value = false
  }
}

async function accept(o) {
  await ElMessageBox.confirm(`确认接单「${o.orderNo}」？接单后请与宠主电话确认上门时间。`, '接单确认', { type: 'info' })
  await orderApi.accept(o.id)
  ElMessage.success('接单成功，请尽快联系宠主')
  load()
}

onMounted(() => {
  load()
  timer = setInterval(() => { pool.value = [...pool.value] }, 30000)
})
onUnmounted(() => timer && clearInterval(timer))
</script>

<style scoped>
.kpis { display: grid; grid-template-columns: repeat(4, 1fr); gap: 16px; margin-bottom: 16px; }
.list { display: flex; flex-direction: column; gap: 12px; }
.job {
  background: #fff; border-radius: 14px; box-shadow: var(--sh); padding: 18px;
  display: flex; gap: 16px; align-items: center; border-left: 4px solid var(--warn);
}
.job.urgent { border-left-color: var(--danger); background: linear-gradient(90deg, rgba(180, 87, 78, .045), #fff 40%); }
.job .pic { width: 76px; height: 76px; border-radius: 12px; object-fit: cover; background: var(--brand-l); }
.job .info { flex: 1; min-width: 0; }
.job .info h3 { font-size: 16px; font-weight: 600; margin-bottom: 4px; }
.job .info p { font-size: 13px; color: var(--t2); margin: 2px 0; }
.job .right { text-align: right; }
.cd { font-size: 20px; font-weight: 600; color: var(--warn); }
.cd.hot { color: var(--danger); }
</style>
