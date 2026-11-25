<template>
  <div class="dash">
    <div class="stats">
      <div class="stat">
        <div class="k">今日预约</div>
        <div class="v num">{{ kpi.todayOrders || 0 }}</div>
        <div class="d">本月累计 ¥{{ ((kpi.monthRevenue || 0) / 1000).toFixed(1) }}k</div>
      </div>
      <div class="stat g">
        <div class="k">待接单</div>
        <div class="v num">{{ kpi.waitAccept || 0 }}</div>
        <div class="d">需 30 分钟内响应</div>
      </div>
      <div class="stat b">
        <div class="k">在途订单</div>
        <div class="v num">{{ kpi.inTransit || 0 }}</div>
        <div class="d">接单 / 接送 / 已火化</div>
      </div>
      <div class="stat p">
        <div class="k">本月营收</div>
        <div class="v num">{{ money(kpi.monthRevenue) }}</div>
        <div class="d">含服务与纪念品</div>
      </div>
      <div class="stat">
        <div class="k">寄存中骨灰</div>
        <div class="v num">{{ kpi.storing || 0 }}</div>
        <div class="d">30 天内到期 {{ kpi.expiring30 || 0 }}</div>
      </div>
      <div class="stat g">
        <div class="k">纪念页</div>
        <div class="v num">{{ kpi.memorialCount || 0 }}</div>
        <div class="d">累计访问 {{ kpi.memorialViews || 0 }}</div>
      </div>
    </div>

    <div class="row r2">
      <div class="card">
        <div class="card-h"><h2>近 7 日订单趋势</h2><div class="sp"></div><span class="pill">按日</span></div>
        <div class="chart"><EChart :option="trendOpt" /></div>
      </div>
      <div class="card">
        <div class="card-h"><h2>服务类型占比</h2></div>
        <div class="chart"><EChart :option="pieOpt" /></div>
      </div>
    </div>

    <div class="row r3">
      <div class="card">
        <div class="card-h"><h2>近 6 月营收</h2></div>
        <div class="chart sm"><EChart :option="revenueOpt" /></div>
      </div>
      <div class="card">
        <div class="card-h"><h2>火化师工作量</h2></div>
        <div class="chart sm"><EChart :option="workloadOpt" /></div>
      </div>
      <div class="card">
        <div class="card-h"><h2>寄存到期分布</h2></div>
        <div class="chart sm"><EChart :option="expireOpt" /></div>
      </div>
      <div class="card">
        <div class="card-h"><h2>订单状态</h2></div>
        <div class="chart sm"><EChart :option="funnelOpt" /></div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import EChart from '@/components/EChart.vue'
import { statApi } from '@/api'
import { money } from '@/utils/format'

const data = ref({ kpi: {}, orderTrend: [], servicePie: [], revenueByMonth: [], crematorWorkload: [], storageExpire: [], statusFunnel: [] })
const kpi = computed(() => data.value.kpi || {})

const AXIS = { axisLine: { lineStyle: { color: '#E6E0D6' } }, axisLabel: { color: '#9C9A93', fontSize: 11 }, axisTick: { show: false } }
const SPLIT = { splitLine: { lineStyle: { color: '#F0EEE9' } } }

const trendOpt = computed(() => ({
  grid: { left: 8, right: 12, top: 16, bottom: 4, containLabel: true },
  tooltip: { trigger: 'axis' },
  xAxis: { type: 'category', data: (data.value.orderTrend || []).map(i => i.date), ...AXIS },
  yAxis: { type: 'value', minInterval: 1, ...AXIS, ...SPLIT },
  series: [{
    type: 'line', smooth: true, symbolSize: 6,
    data: (data.value.orderTrend || []).map(i => i.count),
    itemStyle: { color: '#B5854B' }, lineStyle: { width: 2.5, color: '#B5854B' },
    areaStyle: {
      color: {
        type: 'linear', x: 0, y: 0, x2: 0, y2: 1,
        colorStops: [{ offset: 0, color: 'rgba(181,133,75,.28)' }, { offset: 1, color: 'rgba(181,133,75,0)' }]
      }
    }
  }]
}))

const pieOpt = computed(() => ({
  tooltip: { trigger: 'item' },
  legend: { bottom: 0, itemWidth: 8, itemHeight: 8, textStyle: { color: '#6B6A65', fontSize: 11 } },
  color: ['#B5854B', '#5B7C99', '#C98B84'],
  series: [{
    type: 'pie', radius: ['44%', '68%'], center: ['50%', '44%'],
    label: { show: false },
    data: data.value.servicePie || []
  }]
}))

const revenueOpt = computed(() => ({
  grid: { left: 4, right: 8, top: 14, bottom: 2, containLabel: true },
  tooltip: { trigger: 'axis', valueFormatter: v => '¥' + v },
  xAxis: { type: 'category', data: (data.value.revenueByMonth || []).map(i => i.month.slice(5) + ' 月'), ...AXIS },
  yAxis: { type: 'value', ...AXIS, ...SPLIT, axisLabel: { color: '#9C9A93', fontSize: 10, formatter: v => v / 1000 + 'k' } },
  series: [{
    type: 'bar', barWidth: 14,
    data: (data.value.revenueByMonth || []).map(i => i.amount),
    itemStyle: { borderRadius: [4, 4, 0, 0], color: '#B5854B' }
  }]
}))

const workloadOpt = computed(() => {
  const list = [...(data.value.crematorWorkload || [])].reverse()
  return {
    grid: { left: 4, right: 16, top: 10, bottom: 2, containLabel: true },
    tooltip: { trigger: 'axis' },
    xAxis: { type: 'value', ...AXIS, ...SPLIT, axisLabel: { show: false } },
    yAxis: { type: 'category', data: list.map(i => i.name), ...AXIS },
    series: [{
      type: 'bar', barWidth: 10,
      data: list.map(i => i.count),
      label: { show: true, position: 'right', color: '#6B6A65', fontSize: 11 },
      itemStyle: { borderRadius: [0, 5, 5, 0], color: '#2F4B47' }
    }]
  }
})

const expireOpt = computed(() => ({
  tooltip: { trigger: 'item' },
  legend: { bottom: 0, itemWidth: 8, itemHeight: 8, textStyle: { color: '#6B6A65', fontSize: 11 } },
  color: ['#C9863F', '#B5854B', '#5A8F6B', '#B4574E'],
  series: [{
    type: 'pie', radius: ['40%', '62%'], center: ['50%', '42%'], label: { show: false },
    data: data.value.storageExpire || []
  }]
}))

const funnelOpt = computed(() => ({
  grid: { left: 4, right: 8, top: 22, bottom: 2, containLabel: true },
  tooltip: { trigger: 'axis' },
  xAxis: { type: 'category', data: (data.value.statusFunnel || []).map(i => i.name), ...AXIS, axisLabel: { color: '#9C9A93', fontSize: 10, interval: 0 } },
  // 预留 30% 顶部留白，避免最高柱的数值标签被裁掉
  yAxis: { type: 'value', minInterval: 1, max: v => Math.max(2, Math.ceil(v.max * 1.3)), ...AXIS, ...SPLIT, axisLabel: { show: false } },
  series: [{
    type: 'bar', barWidth: 18,
    data: (data.value.statusFunnel || []).map((i, idx) => ({
      value: i.value,
      itemStyle: { color: ['#C9863F', '#5B7C99', '#5B7C99', '#B5854B', '#5A8F6B'][idx], borderRadius: [4, 4, 0, 0] }
    })),
    label: { show: true, position: 'top', color: '#6B6A65', fontSize: 11 }
  }]
}))

onMounted(async () => {
  data.value = await statApi.dashboard()
})
</script>

<style scoped>
.dash { display: flex; flex-direction: column; gap: 16px; height: calc(100vh - 100px); }
.stats { display: grid; grid-template-columns: repeat(6, 1fr); gap: 14px; flex: 0 0 auto; }
.stat { padding: 12px 14px; height: 92px; }
.stat .v { font-size: 24px; }
.row { display: grid; gap: 14px; flex: 1 1 0; min-height: 0; }
.r2 { grid-template-columns: 1.55fr 1fr; }
.r3 { grid-template-columns: repeat(4, 1fr); }
.card { display: flex; flex-direction: column; min-height: 0; padding: 16px 18px; }
.card-h { margin-bottom: 8px; }
.card-h h2 { font-size: 15px; }
.chart { flex: 1 1 0; min-height: 0; }
.pill { font-size: 12px; color: var(--brand-d); background: var(--brand-l); padding: 2px 10px; border-radius: 999px; }
</style>
