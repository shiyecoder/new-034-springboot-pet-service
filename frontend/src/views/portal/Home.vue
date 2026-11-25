<template>
  <div class="home">
    <!-- 首屏 -->
    <section class="hero">
      <img class="cover" :src="banner" alt="安宁宠物告别">
      <div class="veil"></div>
      <div class="wrap hinner">
        <div class="hl">
          <span class="kicker"><Icon name="heart" :size="13" /> 24 小时接待 · 市区 30 分钟响应</span>
          <h1>陪它走完<br>最后一程</h1>
          <p>独立炉位、全程录像、骨灰编号唯一可查。从接运、告别到骨灰寄存与纪念页，每一步都写进订单，随时可查。</p>
          <div class="cta">
            <el-button type="primary" size="large" @click="go('/portal/booking')">在线预约</el-button>
            <el-button size="large" plain class="ghost" @click="toAnchor('services')">查看价目</el-button>
          </div>
          <div class="tip"><Icon name="phone" :size="13" /> 紧急情况请直接致电 400-800-1234</div>
        </div>
        <div class="hcard">
          <div class="hi"><b class="num">{{ stat.families || 0 }}</b><span>已陪伴的家庭</span></div>
          <div class="hi"><b class="num">{{ stat.views || 0 }}</b><span>纪念页累计到访</span></div>
          <div class="hi"><b class="num">30<i>min</i></b><span>市区上门响应</span></div>
        </div>
      </div>
    </section>

    <div class="wrap main">
      <!-- 服务流程 -->
      <section class="blk">
        <div class="blk-h">
          <h2>四步，把告别安顿好</h2>
          <p>所有节点由专员在系统内登记，你在「我的订单」里能看到每一步发生的时间。</p>
        </div>
        <div class="steps">
          <div v-for="(s, i) in flows" :key="s.t" class="step">
            <div class="si"><Icon :name="s.icon" :size="20" /></div>
            <div class="sn num">0{{ i + 1 }}</div>
            <b>{{ s.t }}</b>
            <p>{{ s.d }}</p>
          </div>
        </div>
      </section>

      <!-- 服务价目 -->
      <section id="services" class="blk">
        <div class="blk-h">
          <h2>服务与价目</h2>
          <p>价格公开，下单时按所选项目结算，不额外加价。</p>
          <div class="sp"></div>
          <el-button link type="primary" @click="go('/portal/booking')">去预约 <Icon name="arrow" :size="13" /></el-button>
        </div>
        <div class="svcs">
          <div v-for="s in services" :key="s.id" class="svc">
            <div class="svc-img">
              <img :src="s.cover" :alt="s.name">
              <span class="tag" :class="'t' + s.serviceType">{{ typeText(s.serviceType) }}</span>
            </div>
            <div class="svc-b">
              <b>{{ s.name }}</b>
              <p>{{ s.description }}</p>
              <div class="svc-f">
                <span class="price num">{{ $money(s.price) }}</span>
                <span class="dur"><Icon name="clock" :size="12" /> 约 {{ s.durationMin }} 分钟</span>
              </div>
              <el-button class="svc-btn" @click="book(s)">预约此项目</el-button>
            </div>
          </div>
        </div>
      </section>

      <!-- 纪念墙 -->
      <section class="blk">
        <div class="blk-h">
          <h2>纪念墙</h2>
          <p>它们被好好记住。点开可以读一段主人写给它的话。</p>
          <div class="sp"></div>
          <el-button link type="primary" @click="go('/portal/memorial')">全部纪念页 <Icon name="arrow" :size="13" /></el-button>
        </div>
        <div class="wall">
          <div v-for="m in memorials" :key="m.petId" class="wcard" @click="go('/portal/memorial/' + m.petId)">
            <img :src="m.cover || '/uploads/seed/memorial/01.jpg'" :alt="m.petName">
            <div class="wb">
              <b>{{ m.petName }}</b>
              <span class="muted">{{ m.breed }} · {{ years(m.birthDate, m.passDate) }}</span>
              <p>{{ m.message }}</p>
              <span class="vc"><Icon name="heart" :size="12" /> {{ m.viewCount || 0 }} 次到访</span>
            </div>
          </div>
        </div>
      </section>

      <!-- 纪念品 -->
      <section class="blk">
        <div class="blk-h">
          <h2>带它回家</h2>
          <p>骨灰饰品、爪印、毛发纪念与相框，可按自家孩子的样子定制。</p>
          <div class="sp"></div>
          <el-button link type="primary" @click="go('/portal/goods')">全部纪念品 <Icon name="arrow" :size="13" /></el-button>
        </div>
        <div class="goods">
          <div v-for="g in goods" :key="g.id" class="gcard" @click="go('/portal/goods')">
            <img :src="g.cover" :alt="g.name">
            <div class="gb">
              <b>{{ g.name }}</b>
              <span class="muted">{{ g.category }} · 已售 {{ g.sales || 0 }}</span>
              <span class="price num">{{ $money(g.price) }}</span>
            </div>
          </div>
        </div>
      </section>

      <!-- 公告 -->
      <section class="blk last">
        <div class="blk-h"><h2>服务公告</h2><div class="sp"></div>
          <el-button link type="primary" @click="go('/portal/notices')">全部公告 <Icon name="arrow" :size="13" /></el-button>
        </div>
        <div class="notices">
          <div v-for="n in notices" :key="n.id" class="notice" @click="go('/portal/notices')">
            <span class="dot"></span>
            <b>{{ n.title }}</b>
            <span class="sp"></span>
            <span class="muted">{{ $fmtDate(n.publishAt || n.createTime) }}</span>
          </div>
          <div v-if="!notices.length" class="empty">暂无公告</div>
        </div>
      </section>
    </div>
  </div>
</template>

<script setup>
import { onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import Icon from '@/components/Icon.vue'
import { publicApi } from '@/api'

const router = useRouter()
const banner = '/uploads/seed/banner/01.jpg'
const services = ref([])
const goods = ref([])
const memorials = ref([])
const notices = ref([])
const stat = ref({})

const flows = [
  { icon: 'phone', t: '致电或在线预约', d: '说明情况与地址，专员 30 分钟内确认到场时间' },
  { icon: 'truck', t: '专车上门接运', d: '专用担架、消毒与遗体袋，全程轻声，可按要求留出告别时间' },
  { icon: 'flame', t: '单独火化并录像', d: '独立炉位、编号入册，全流程录像回传，可预约观礼' },
  { icon: 'urn', t: '骨灰归还与纪念', d: '骨灰装盒交付，可寄存、可定制纪念品，并开一个纪念页' }
]

function typeText(t) {
  return t === 1 ? '单独火化' : t === 2 ? '集体火化' : '仅接送'
}

function years(b, p) {
  if (!b || !p) return '—'
  const m = (new Date(p.replace(/-/g, '/')) - new Date(b.replace(/-/g, '/'))) / 2629800000
  const y = Math.floor(m / 12)
  return y > 0 ? `${y} 年 ${Math.round(m % 12)} 个月` : `${Math.round(m)} 个月`
}

function go(p) {
  router.push(p)
}

function toAnchor(id) {
  const el = document.getElementById(id)
  if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' })
}

function book(s) {
  router.push({ path: '/portal/booking', query: { itemId: s.id } })
}

onMounted(async () => {
  const d = await publicApi.home()
  services.value = d.services || []
  goods.value = d.goods || []
  memorials.value = d.memorials || []
  notices.value = d.notices || []
  stat.value = d.stat || {}
})
</script>

<style scoped>
.wrap { max-width: 1240px; margin: 0 auto; padding: 0 24px; }

/* 首屏 */
.hero { position: relative; height: 520px; overflow: hidden; background: var(--green-d); }
.hero .cover { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; object-position: center 42%; }
.hero .veil {
  position: absolute; inset: 0;
  background: linear-gradient(100deg, rgba(31, 51, 47, .88) 0%, rgba(31, 51, 47, .72) 42%, rgba(31, 51, 47, .18) 100%);
}
.hinner { position: relative; height: 100%; display: flex; align-items: center; gap: 40px; }
.hl { flex: 1; color: #fff; max-width: 560px; }
.kicker {
  display: inline-flex; align-items: center; gap: 6px; font-size: 12px; letter-spacing: .5px;
  background: rgba(255, 255, 255, .14); border: 1px solid rgba(255, 255, 255, .22);
  padding: 5px 12px; border-radius: 999px; margin-bottom: 18px;
}
.hl h1 { font-size: 46px; line-height: 1.28; font-weight: 700; letter-spacing: 2px; margin-bottom: 16px; }
.hl p { color: rgba(255, 255, 255, .82); font-size: 15px; line-height: 1.9; margin: 0 0 26px; }
.cta { display: flex; gap: 12px; }
.cta :deep(.el-button--primary) { --el-button-bg-color: var(--brand); --el-button-border-color: var(--brand); }
.ghost { background: transparent !important; border-color: rgba(255, 255, 255, .5) !important; color: #fff !important; }
.ghost:hover { border-color: #fff !important; background: rgba(255, 255, 255, .1) !important; }
.tip { margin-top: 20px; font-size: 13px; color: rgba(255, 255, 255, .62); display: flex; align-items: center; gap: 6px; }

.hcard {
  width: 268px; background: rgba(255, 255, 255, .1); border: 1px solid rgba(255, 255, 255, .18);
  border-radius: 16px; padding: 8px 20px; backdrop-filter: blur(10px); color: #fff;
}
.hcard .hi { padding: 16px 0; border-bottom: 1px dashed rgba(255, 255, 255, .18); }
.hcard .hi:last-child { border-bottom: 0; }
.hcard b { font-size: 30px; font-weight: 600; display: block; line-height: 1.2; }
.hcard b i { font-size: 14px; font-style: normal; margin-left: 2px; }
.hcard span { font-size: 12px; color: rgba(255, 255, 255, .68); }

/* 区块 */
.main { padding-top: 46px; }
.blk { margin-bottom: 46px; }
.blk.last { margin-bottom: 0; }
.blk-h { display: flex; align-items: baseline; gap: 12px; margin-bottom: 20px; }
.blk-h h2 { font-size: 22px; font-weight: 600; letter-spacing: .5px; }
.blk-h p { margin: 0; color: var(--t2); font-size: 13px; }
.blk-h .sp { flex: 1; }

/* 流程 */
.steps { display: grid; grid-template-columns: repeat(4, 1fr); gap: 16px; }
.step { background: #fff; border-radius: 14px; padding: 22px 20px; box-shadow: var(--sh); position: relative; }
.step .si {
  width: 40px; height: 40px; border-radius: 12px; background: var(--brand-l); color: var(--brand-d);
  display: grid; place-items: center; margin-bottom: 14px;
}
.step .sn { position: absolute; top: 20px; right: 20px; font-size: 22px; font-weight: 700; color: #EFE9DE; }
.step b { display: block; font-size: 15px; margin-bottom: 6px; }
.step p { margin: 0; color: var(--t2); font-size: 13px; line-height: 1.8; }

/* 价目 */
.svcs { display: grid; grid-template-columns: repeat(3, 1fr); gap: 18px; }
.svc { background: #fff; border-radius: 14px; overflow: hidden; box-shadow: var(--sh); display: flex; flex-direction: column; transition: .18s; }
.svc:hover { transform: translateY(-3px); box-shadow: var(--sh2); }
.svc-img { position: relative; }
.svc-img img { width: 100%; aspect-ratio: 16/10; object-fit: cover; display: block; background: var(--brand-l); }
.svc-img .tag {
  position: absolute; left: 12px; top: 12px; font-size: 12px; padding: 3px 10px; border-radius: 999px;
  background: rgba(255, 255, 255, .92); color: var(--brand-d); font-weight: 500;
}
.svc-img .tag.t2 { color: var(--green); }
.svc-img .tag.t3 { color: var(--info); }
.svc-b { padding: 16px 18px 18px; display: flex; flex-direction: column; flex: 1; }
.svc-b b { font-size: 15px; }
.svc-b p { color: var(--t2); font-size: 13px; line-height: 1.75; margin: 6px 0 14px; flex: 1; }
.svc-f { display: flex; align-items: baseline; justify-content: space-between; margin-bottom: 14px; }
.price { font-size: 20px; font-weight: 600; color: var(--brand-d); }
.dur { font-size: 12px; color: var(--t3); display: flex; align-items: center; gap: 4px; }
.svc-btn { width: 100%; }

/* 纪念墙 */
.wall { display: grid; grid-template-columns: repeat(3, 1fr); gap: 18px; }
.wcard { background: #fff; border-radius: 14px; overflow: hidden; box-shadow: var(--sh); cursor: pointer; transition: .18s; }
.wcard:hover { transform: translateY(-3px); box-shadow: var(--sh2); }
.wcard img { width: 100%; aspect-ratio: 3/2; object-fit: cover; display: block; background: var(--brand-l); }
.wb { padding: 14px 16px 16px; }
.wb b { font-size: 15px; }
.wb .muted { font-size: 12px; margin-left: 6px; }
.wb p {
  margin: 8px 0 10px; color: var(--t2); font-size: 13px; line-height: 1.75;
  display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;
}
.vc { font-size: 12px; color: var(--pink); display: inline-flex; align-items: center; gap: 4px; }

/* 纪念品 */
.goods { display: grid; grid-template-columns: repeat(4, 1fr); gap: 18px; }
.gcard { background: #fff; border-radius: 14px; overflow: hidden; box-shadow: var(--sh); cursor: pointer; transition: .18s; }
.gcard:hover { transform: translateY(-3px); box-shadow: var(--sh2); }
.gcard img { width: 100%; aspect-ratio: 1/1; object-fit: cover; display: block; background: var(--brand-l); }
.gb { padding: 12px 14px 14px; }
.gb b { font-size: 14px; display: block; }
.gb .muted { font-size: 12px; display: block; margin: 4px 0 8px; }
.gb .price { font-size: 16px; }

/* 公告 */
.notices { background: #fff; border-radius: 14px; box-shadow: var(--sh); padding: 6px 20px; }
.notice {
  display: flex; align-items: center; gap: 10px; padding: 14px 0; border-bottom: 1px dashed var(--line);
  cursor: pointer; font-size: 14px;
}
.notice:last-child { border-bottom: 0; }
.notice:hover b { color: var(--brand-d); }
.notice .sp { flex: 1; }
.notice .dot { background: var(--brand); }
</style>
