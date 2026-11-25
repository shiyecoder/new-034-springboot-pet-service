<template>
  <div class="wrap">
    <div class="head">
      <div>
        <h1>服务公告</h1>
        <p>停炉检修、价格调整、集体追思会安排，都会在这里发布。</p>
      </div>
    </div>

    <div class="cols">
      <div class="list" v-loading="loading">
        <div v-for="n in rows" :key="n.id" class="card ni" :class="{ on: cur && cur.id === n.id }" @click="cur = n">
          <div class="nt">
            <b>{{ n.title }}</b>
            <span v-if="n.targetRole" class="role">{{ roleText(n.targetRole) }}</span>
          </div>
          <div class="nm">
            <span>{{ $fmtDate(n.publishAt || n.createTime) }}</span>
            <span class="sp"></span>
            <span class="more">查看 <Icon name="arrow" :size="12" /></span>
          </div>
        </div>
        <div v-if="!loading && !rows.length" class="empty box">暂无公告</div>
      </div>

      <div class="detail">
        <div v-if="cur" class="card art">
          <div class="meta">
            <span class="pill">公告</span>
            <span>{{ $fmt(cur.publishAt || cur.createTime) }}</span>
          </div>
          <h2>{{ cur.title }}</h2>
          <div class="line"></div>
          <p class="content">{{ cur.content }}</p>
          <div class="foot">
            <span>安宁宠物告别 · 杭州</span>
            <span class="sp"></span>
            <router-link to="/portal/booking" class="cta">预约服务 <Icon name="arrow" :size="12" /></router-link>
          </div>
        </div>
        <div v-else class="card art empty">左侧选择一条公告查看</div>
      </div>
    </div>

    <div class="help card">
      <div class="hi"><Icon name="phone" :size="18" /></div>
      <div class="hb">
        <b>有紧急情况？直接打电话更快</b>
        <p>24 小时热线 400-800-1234，市区 30 分钟内到场；夜间与节假日同样有人接听。</p>
      </div>
      <el-button type="primary" @click="$router.push('/portal/booking')">在线预约</el-button>
    </div>
  </div>
</template>

<script setup>
import { onMounted, ref } from 'vue'
import Icon from '@/components/Icon.vue'
import { noticeApi } from '@/api'

const rows = ref([])
const cur = ref(null)
const loading = ref(false)

const ROLE = { admin: '管理员', staff: '服务专员', cremator: '火化师', owner: '宠主' }

function roleText(r) {
  return ROLE[r] || r
}

onMounted(async () => {
  loading.value = true
  try {
    const d = await noticeApi.list({ page: 1, size: 20 })
    rows.value = d.records || []
    cur.value = rows.value[0] || null
  } finally {
    loading.value = false
  }
})
</script>

<style scoped>
.wrap { max-width: 1240px; margin: 0 auto; padding: 34px 24px 0; }
.head { margin-bottom: 20px; }
.head h1 { font-size: 24px; font-weight: 600; letter-spacing: .5px; }
.head p { margin: 6px 0 0; color: var(--t2); font-size: 13px; }

.cols { display: grid; grid-template-columns: 380px 1fr; gap: 18px; align-items: start; }
.list { display: flex; flex-direction: column; gap: 10px; min-height: 80px; }
.ni { padding: 14px 16px; cursor: pointer; transition: .15s; }
.ni:hover { box-shadow: var(--sh2); }
.ni.on { border-left: 3px solid var(--brand); background: #FFFDF9; }
.nt { display: flex; align-items: center; gap: 8px; margin-bottom: 8px; }
.nt b { font-size: 14px; font-weight: 500; line-height: 1.5; }
.ni.on .nt b { font-weight: 600; }
.role { font-size: 11px; padding: 1px 7px; border-radius: 999px; background: var(--brand-l); color: var(--brand-d); flex: none; }
.nm { display: flex; align-items: center; font-size: 12px; color: var(--t3); }
.nm .sp { flex: 1; }
.more { display: flex; align-items: center; gap: 3px; }
.ni.on .more { color: var(--brand-d); }
.empty.box { background: #fff; border-radius: 14px; box-shadow: var(--sh); }

.art { padding: 28px 32px 22px; }
.meta { display: flex; align-items: center; gap: 10px; font-size: 12.5px; color: var(--t3); margin-bottom: 12px; }
.pill { font-size: 11.5px; padding: 2px 10px; border-radius: 999px; background: var(--brand-l); color: var(--brand-d); }
.art h2 { font-size: 21px; font-weight: 600; line-height: 1.5; }
.line { height: 1px; background: var(--line); margin: 16px 0 18px; }
.content { font-size: 14.5px; line-height: 2.05; color: var(--t1); white-space: pre-wrap; margin: 0 0 26px; }
.foot { display: flex; align-items: center; font-size: 12.5px; color: var(--t3); border-top: 1px dashed var(--line); padding-top: 14px; }
.foot .sp { flex: 1; }
.cta { color: var(--brand-d); display: inline-flex; align-items: center; gap: 4px; }
.art.empty { padding: 60px 0; text-align: center; color: var(--t3); }

.help { display: flex; align-items: center; gap: 16px; margin-top: 22px; padding: 18px 22px; }
.hi { width: 40px; height: 40px; border-radius: 12px; background: var(--brand-l); color: var(--brand-d); display: grid; place-items: center; }
.hb b { font-size: 14.5px; }
.hb p { margin: 4px 0 0; font-size: 12.5px; color: var(--t2); }
.help .el-button { margin-left: auto; }
</style>
