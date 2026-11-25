<template>
  <div class="wrap">
    <div class="head">
      <div>
        <h1>纪念品定制</h1>
        <p>骨灰可以做成一只戒指，爪印可以留在一块陶片上。想留一点什么，都可以。</p>
      </div>
      <div class="cat-all">
        <span v-for="c in cats" :key="c" class="chip" :class="{ on: cat === c }" @click="cat = c">{{ c }}</span>
      </div>
    </div>

    <div v-loading="loading" class="grid">
      <div v-for="g in shown" :key="g.id" class="card gc">
        <div class="gi">
          <img :src="g.cover" :alt="g.name">
          <span class="cc">{{ g.category }}</span>
        </div>
        <div class="gb">
          <b>{{ g.name }}</b>
          <p>{{ g.description }}</p>
          <div class="gf">
            <span class="price num">{{ $money(g.price) }}</span>
            <span class="muted">已售 {{ g.sales || 0 }} · 库存 {{ g.stock || 0 }}</span>
          </div>
          <el-button class="gbtn" @click="openOrder(g)">定制这件</el-button>
        </div>
      </div>
      <div v-if="!loading && !shown.length" class="empty box">该分类下暂无纪念品</div>
    </div>

    <!-- 我的定制订单 -->
    <div class="card orders">
      <div class="card-h"><h2>我的定制订单</h2><div class="sp"></div>
        <span class="muted" style="font-size:12.5px">共 {{ orders.length }} 单</span>
      </div>
      <el-table :data="orders" size="default" v-if="orders.length">
        <el-table-column label="纪念品" min-width="220">
          <template #default="{ row }">
            <div class="orow">
              <img :src="row.goodsCover" alt="">
              <div>
                <b>{{ row.goodsName }}</b>
                <span class="muted">{{ row.category }}</span>
              </div>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="orderNo" label="订单号" min-width="170">
          <template #default="{ row }"><span class="mono">{{ row.orderNo }}</span></template>
        </el-table-column>
        <el-table-column prop="petName" label="纪念对象" min-width="100">
          <template #default="{ row }">{{ row.petName || '—' }}</template>
        </el-table-column>
        <el-table-column label="数量" width="80" align="center">
          <template #default="{ row }">×{{ row.quantity }}</template>
        </el-table-column>
        <el-table-column label="金额" min-width="110" align="right">
          <template #default="{ row }"><span class="num">{{ $money(row.amount) }}</span></template>
        </el-table-column>
        <el-table-column label="状态" min-width="100" align="center">
          <template #default="{ row }">
            <el-tag :type="tagType(row.status)" effect="light" round size="small">{{ statusText(row.status) }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="下单时间" min-width="140">
          <template #default="{ row }">{{ $fmt(row.createTime) }}</template>
        </el-table-column>
      </el-table>
      <div v-else class="empty small">还没有定制订单。挑一件，把它留在身边。</div>
    </div>

    <!-- 下单 -->
    <el-dialog v-model="dlg" title="定制纪念品" width="560px">
      <div v-if="cur" class="od">
        <img :src="cur.cover" :alt="cur.name">
        <div class="odr">
          <b>{{ cur.name }}</b>
          <span class="muted">{{ cur.category }}</span>
          <p>{{ cur.description }}</p>
        </div>
      </div>
      <el-form :model="form" label-width="86px" style="margin-top:14px">
        <el-form-item label="纪念对象">
          <el-select v-model="form.petId" placeholder="选择一只宠物（可不选）" clearable style="width:100%">
            <el-option v-for="p in pets" :key="p.id" :label="p.name + '（' + p.species + '）'" :value="p.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="数量">
          <el-input-number v-model="form.quantity" :min="1" :max="cur ? Math.max(cur.stock || 1, 1) : 9" />
        </el-form-item>
        <el-form-item label="备注">
          <el-input v-model="form.remark" type="textarea" :rows="3" maxlength="150" show-word-limit
                    placeholder="想刻的字、需要的尺寸、毛发或爪印的寄送方式…" />
        </el-form-item>
        <el-form-item label="合计">
          <span class="price num">{{ $money(total) }}</span>
          <span class="muted" style="font-size:12px;margin-left:10px">制作周期约 7—15 个工作日</span>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="submit">提交定制</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { goodsApi, petApi, dictApi } from '@/api'

const list = ref([])
const orders = ref([])
const pets = ref([])
const cats = ref(['全部'])
const cat = ref('全部')
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)
const cur = ref(null)

const form = reactive({ petId: null, quantity: 1, remark: '' })
const total = computed(() => (cur.value ? Number(cur.value.price) * form.quantity : 0))

const shown = computed(() => (cat.value === '全部' ? list.value : list.value.filter(g => g.category === cat.value)))

function statusText(s) {
  return ['待确认', '制作中', '已发货', '已完成'][s] || '—'
}

function tagType(s) {
  return ['warning', 'primary', 'info', 'success'][s] || 'info'
}

async function load() {
  loading.value = true
  try {
    list.value = (await goodsApi.list()) || []
  } finally {
    loading.value = false
  }
}

async function loadOrders() {
  const d = await goodsApi.orders({ page: 1, size: 20 })
  orders.value = d.records || []
}

function openOrder(g) {
  cur.value = g
  Object.assign(form, { petId: pets.value[0]?.id ?? null, quantity: 1, remark: '' })
  dlg.value = true
}

async function submit() {
  saving.value = true
  try {
    const d = await goodsApi.createOrder({
      goodsId: cur.value.id,
      petId: form.petId,
      quantity: form.quantity,
      remark: form.remark
    })
    ElMessage.success(`定制单 ${d.orderNo} 已提交，客服会联系你确认样式`)
    dlg.value = false
    await Promise.all([load(), loadOrders()])
  } finally {
    saving.value = false
  }
}

onMounted(async () => {
  const [d, ps] = await Promise.all([dictApi.all(), petApi.mine()])
  pets.value = ps || []
  const cs = [...new Set((d.goodsCategory || []).map(x => x.label))]
  cats.value = ['全部', ...cs]
  await Promise.all([load(), loadOrders()])
})
</script>

<style scoped>
.wrap { max-width: 1240px; margin: 0 auto; padding: 34px 24px 0; }
.head { display: flex; align-items: flex-end; gap: 20px; margin-bottom: 20px; }
.head h1 { font-size: 24px; font-weight: 600; letter-spacing: .5px; }
.head p { margin: 6px 0 0; color: var(--t2); font-size: 13px; }
.cat-all { margin-left: auto; display: flex; gap: 8px; flex-wrap: wrap; }
.chip {
  font-size: 13px; padding: 6px 14px; border-radius: 999px; background: #fff; color: var(--t2);
  cursor: pointer; box-shadow: var(--sh);
}
.chip:hover { color: var(--brand-d); }
.chip.on { background: var(--brand); color: #fff; box-shadow: none; }

.grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 18px; min-height: 100px; }
.gc { padding: 0; overflow: hidden; display: flex; flex-direction: column; }
.gi { position: relative; }
.gi img { width: 100%; aspect-ratio: 1/1; object-fit: cover; display: block; background: var(--brand-l); }
.cc {
  position: absolute; left: 12px; top: 12px; font-size: 11.5px; padding: 2px 9px;
  border-radius: 999px; background: rgba(255, 255, 255, .92); color: var(--green-d);
}
.gb { padding: 14px 16px 16px; display: flex; flex-direction: column; flex: 1; }
.gb b { font-size: 14.5px; }
.gb p {
  margin: 6px 0 12px; font-size: 12.5px; color: var(--t2); line-height: 1.7; flex: 1;
  display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;
}
.gf { display: flex; align-items: baseline; justify-content: space-between; margin-bottom: 12px; }
.price { font-size: 18px; font-weight: 600; color: var(--brand-d); }
.gf .muted { font-size: 11.5px; }
.gbtn { width: 100%; }
.empty.box { grid-column: 1 / -1; background: #fff; border-radius: 14px; box-shadow: var(--sh); }

.orders { margin-top: 26px; }
.empty.small { padding: 30px 0; font-size: 13px; }
.orow { display: flex; align-items: center; gap: 10px; }
.orow img { width: 44px; height: 44px; border-radius: 9px; object-fit: cover; background: var(--brand-l); }
.orow div { display: flex; flex-direction: column; }
.orow b { font-size: 13.5px; font-weight: 500; }
.orow .muted { font-size: 11.5px; }

.od { display: flex; gap: 14px; background: #FAF8F4; border-radius: 12px; padding: 12px; }
.od img { width: 84px; height: 84px; border-radius: 10px; object-fit: cover; }
.odr b { font-size: 14.5px; display: block; }
.odr .muted { font-size: 12px; }
.odr p { margin: 6px 0 0; font-size: 12.5px; color: var(--t2); line-height: 1.7; }
</style>
