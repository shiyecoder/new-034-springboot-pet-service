<template>
  <div class="wrap" v-loading="loading">
    <div class="crumb">
      <router-link to="/portal/orders">我的订单</router-link>
      <span>/</span>
      <span>{{ o.orderNo || '订单详情' }}</span>
    </div>

    <!-- 状态头 -->
    <div class="card hero">
      <div class="hl">
        <span class="st" :class="'s' + o.status">{{ o.statusText }}</span>
        <h1>{{ heroText }}</h1>
        <p>{{ heroSub }}</p>
      </div>
      <div class="hr">
        <div class="k">订单金额</div>
        <div class="v price num">{{ $money(o.amount) }}</div>
        <div class="k2">下单 {{ $fmt(o.createTime) }}</div>
      </div>
    </div>

    <div class="cols">
      <div class="left">
        <!-- 时间轴 -->
        <div class="card">
          <div class="card-h"><h2>服务进度</h2><div class="sp"></div>
            <span class="muted" style="font-size:12.5px">共 5 个节点</span>
          </div>
          <div class="tl">
            <div v-for="(n, i) in o.timeline || []" :key="i" class="tn" :class="{ done: n.done, cur: n.done && (i === lastDone) }">
              <div class="dot"><Icon v-if="n.done" name="check" :size="11" /></div>
              <div class="tb">
                <b>{{ n.name }}</b>
                <span>{{ n.time ? $fmt(n.time) : '待进行' }}</span>
              </div>
            </div>
          </div>
        </div>

        <!-- 服务信息 -->
        <div class="card sec">
          <div class="card-h"><h2>服务信息</h2></div>
          <div class="kv">
            <div><span>服务方式</span><b>{{ o.serviceTypeText }}</b></div>
            <div><span>上门时间</span><b>{{ $fmt(o.appointTime) }}</b></div>
            <div class="wide"><span>上门地址</span><b>{{ o.pickupAddress }}</b></div>
            <div class="wide"><span>备注</span><b>{{ o.remark || '—' }}</b></div>
          </div>
        </div>

        <!-- 火化与骨灰 -->
        <div class="card sec">
          <div class="card-h"><h2>火化与骨灰</h2><div class="sp"></div>
            <span v-if="o.ashNo" class="ash"><Icon name="urn" :size="13" /> 编号 {{ o.ashNo }}</span>
          </div>
          <div v-if="o.cremationId" class="kv">
            <div><span>火化炉位</span><b>{{ o.furnaceNo || '—' }}</b></div>
            <div><span>火化时段</span><b>{{ $fmt(o.cremationStart) }} — {{ $fmtTime(o.cremationEnd) }}</b></div>
            <div><span>骨灰盒</span><b>{{ o.ashNo || '集体火化不提供骨灰' }}</b></div>
            <div><span>寄存位置</span><b>{{ o.storagePosition || '未寄存' }}</b></div>
            <div v-if="o.storageExpire"><span>寄存到期</span><b>{{ $fmtDate(o.storageExpire) }}</b></div>
          </div>
          <div v-else class="empty small">专员完成接送后会在此更新火化登记信息。</div>

          <div v-if="o.videoUrl" class="video">
            <div class="vh"><Icon name="video" :size="14" /> 全程录像 · 仅本人可看</div>
            <video :src="o.videoUrl" controls preload="metadata" :poster="videoPoster"></video>
          </div>
        </div>
      </div>

      <div class="right">
        <div class="card">
          <div class="pet">
            <img :src="o.petPhoto || '/uploads/seed/pet/01.jpg'" :alt="o.petName">
            <div>
              <b>{{ o.petName }}</b>
              <span class="muted">{{ o.species }}<template v-if="o.breed"> · {{ o.breed }}</template></span>
              <span class="muted">{{ o.petWeight ? o.petWeight + ' kg' : '—' }}</span>
            </div>
          </div>
          <div class="kv sm">
            <div><span>生日</span><b>{{ $fmtDate(o.petBirthDate) }}</b></div>
            <div><span>离世</span><b>{{ $fmtDate(o.petPassDate) }}</b></div>
          </div>
          <el-button class="wbtn" @click="$router.push('/portal/memorial/' + o.petId)">查看纪念页</el-button>
        </div>

        <div class="card sec">
          <div class="card-h"><h2>服务专员</h2></div>
          <div v-if="o.staffName" class="staff">
            <div class="av"><Icon name="user" :size="18" /></div>
            <div class="si">
              <b>{{ o.staffName }}</b>
              <span>{{ o.staffPhone }}</span>
            </div>
            <a class="call" :href="'tel:' + o.staffPhone"><Icon name="phone" :size="14" /></a>
          </div>
          <div v-else class="empty small">尚未分配专员，接单后会显示联系方式。</div>
        </div>

        <div class="card sec">
          <div class="card-h"><h2>需要帮助</h2></div>
          <p class="help">火化前如需调整上门时间或补充遗物，请直接联系专员；紧急情况可拨 400-800-1234。</p>
          <el-button class="wbtn" @click="$router.push('/portal/booking')">再预约一次</el-button>
          <el-button class="wbtn" @click="$router.push('/portal/orders')">返回订单列表</el-button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import { useRoute } from 'vue-router'
import Icon from '@/components/Icon.vue'
import { orderApi } from '@/api'

const route = useRoute()
const o = ref({})
const loading = ref(false)
const videoPoster = '/uploads/seed/memorial/02.jpg'

const lastDone = computed(() => {
  const arr = o.value.timeline || []
  let idx = -1
  arr.forEach((n, i) => { if (n.done) idx = i })
  return idx
})

const HERO = {
  0: ['已提交，等待专员接单', '通常 30 分钟内会接到确认电话，请保持手机畅通。'],
  1: ['专员已接单', '专员正在准备接送，出发前会再联系你一次。'],
  2: ['已接运，前往火化中心', '到达后会登记火化，全程录像，结束后回传骨灰编号。'],
  3: ['火化已完成', '骨灰已装盒并编号，可查看录像，也可选择骨灰寄存。'],
  4: ['服务已完成', '感谢你的信任。愿它在记忆里一直健康、一直爱你。']
}

const heroText = computed(() => (HERO[o.value.status] || ['', ''])[0])
const heroSub = computed(() => (HERO[o.value.status] || ['', ''])[1])

onMounted(async () => {
  loading.value = true
  try {
    o.value = await orderApi.detail(route.params.id)
  } finally {
    loading.value = false
  }
})
</script>

<style scoped>
.wrap { max-width: 1240px; margin: 0 auto; padding: 26px 24px 0; }
.crumb { display: flex; gap: 8px; font-size: 13px; color: var(--t3); margin-bottom: 16px; }
.crumb a:hover { color: var(--brand-d); }

.hero { display: flex; align-items: center; gap: 24px; padding: 24px 26px; background: linear-gradient(96deg, #FFFDFA 0%, #F7F2E9 100%); }
.hl { flex: 1; }
.st { display: inline-block; font-size: 12px; padding: 3px 11px; border-radius: 999px; margin-bottom: 10px; }
.s0 { background: #FDF1E3; color: #B9762B; }
.s1 { background: #EDF1F8; color: #4A6B9A; }
.s2 { background: #F2EEF9; color: #6F5C9C; }
.s3 { background: #EAF2EC; color: #4C7E60; }
.s4 { background: #EFEFEC; color: #7A7A72; }
.hl h1 { font-size: 22px; font-weight: 600; letter-spacing: .5px; }
.hl p { margin: 8px 0 0; color: var(--t2); font-size: 13px; }
.hr { text-align: right; }
.hr .k { font-size: 12px; color: var(--t3); }
.hr .v { font-size: 26px; font-weight: 600; color: var(--brand-d); margin: 2px 0 4px; }
.hr .k2 { font-size: 12px; color: var(--t3); }

.cols { display: grid; grid-template-columns: 1fr 320px; gap: 18px; margin-top: 18px; align-items: start; }
.sec { margin-top: 16px; }

/* 时间轴 */
.tl { padding: 6px 4px 2px; }
.tn { display: flex; gap: 14px; position: relative; padding-bottom: 22px; }
.tn:last-child { padding-bottom: 0; }
.tn::before {
  content: ''; position: absolute; left: 10px; top: 22px; bottom: 0; width: 2px; background: var(--line);
}
.tn:last-child::before { display: none; }
.tn.done::before { background: #DCCBB2; }
.tn .dot {
  width: 22px; height: 22px; border-radius: 50%; background: #fff; border: 2px solid var(--line);
  display: grid; place-items: center; color: transparent; flex: none; z-index: 1;
}
.tn.done .dot { background: var(--brand); border-color: var(--brand); color: #fff; }
.tn.cur .dot { box-shadow: 0 0 0 4px rgba(181, 133, 75, .16); }
.tb { display: flex; align-items: baseline; gap: 12px; padding-top: 1px; }
.tb b { font-size: 14px; font-weight: 500; color: var(--t2); }
.tn.done .tb b { color: var(--t1); font-weight: 600; }
.tb span { font-size: 12.5px; color: var(--t3); }

/* 键值列表 */
.kv { display: grid; grid-template-columns: 1fr 1fr; gap: 14px 24px; }
.kv > div { display: flex; flex-direction: column; gap: 3px; }
.kv .wide { grid-column: 1 / -1; }
.kv span { font-size: 12px; color: var(--t3); }
.kv b { font-size: 14px; font-weight: 500; }
.kv.sm { margin-top: 14px; }

.ash {
  font-size: 12.5px; color: var(--green); background: #ECF2EE; border-radius: 999px;
  padding: 4px 12px; display: inline-flex; align-items: center; gap: 5px;
}
.video { margin-top: 16px; }
.vh { font-size: 12.5px; color: var(--t2); display: flex; align-items: center; gap: 6px; margin-bottom: 8px; }
.video video { width: 100%; max-height: 380px; border-radius: 12px; background: #000; display: block; }
.empty.small { padding: 20px 0; font-size: 13px; }

/* 右栏 */
.pet { display: flex; gap: 12px; padding-bottom: 4px; }
.pet img { width: 64px; height: 64px; border-radius: 11px; object-fit: cover; background: var(--brand-l); }
.pet div { display: flex; flex-direction: column; gap: 2px; }
.pet b { font-size: 15px; }
.pet .muted { font-size: 12px; }
.wbtn { width: 100%; margin: 12px 0 0; }
.staff { display: flex; align-items: center; gap: 12px; }
.av { width: 40px; height: 40px; border-radius: 50%; background: var(--brand-l); color: var(--brand-d); display: grid; place-items: center; }
.si { flex: 1; display: flex; flex-direction: column; }
.si b { font-size: 14px; }
.si span { font-size: 12.5px; color: var(--t2); }
.call {
  width: 34px; height: 34px; border-radius: 50%; background: #ECF2EE; color: var(--green);
  display: grid; place-items: center;
}
.call:hover { background: var(--green); color: #fff; }
.help { font-size: 13px; color: var(--t2); line-height: 1.8; margin: 0; }
</style>
