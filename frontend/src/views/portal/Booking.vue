<template>
  <div class="wrap">
    <div class="head">
      <div>
        <h1>在线预约</h1>
        <p>填写下面三项信息即可提交，专员会在 30 分钟内电话与你确认到场时间。</p>
      </div>
      <div class="hot"><Icon name="phone" :size="14" /> 24 小时热线 400-800-1234</div>
    </div>

    <div class="cols">
      <div class="left">
        <!-- 1 选择宠物 -->
        <div class="card blk">
          <div class="blk-h"><span class="no num">1</span><h2>选择要送别的孩子</h2>
            <div class="sp"></div>
            <el-button link type="primary" @click="go('/portal/pets')">管理宠物档案</el-button>
          </div>
          <div v-if="!pets.length" class="empty">
            还没有宠物档案，先建一份，方便专员核对品种、体重与遗物。<br>
            <el-button type="primary" style="margin-top:12px" @click="go('/portal/pets')">去建档</el-button>
          </div>
          <div v-else class="pets">
            <div v-for="p in pets" :key="p.id" class="pet" :class="{ on: form.petId === p.id }" @click="form.petId = p.id">
              <img :src="p.photo" :alt="p.name">
              <div class="pb">
                <b>{{ p.name }}</b>
                <span class="muted">{{ p.species }}<template v-if="p.breed"> · {{ p.breed }}</template></span>
                <span class="muted">{{ p.weight ? p.weight + ' kg' : '体重未填' }} · 离世 {{ $fmtDate(p.passDate) }}</span>
              </div>
              <span class="chk"><Icon name="check" :size="12" /></span>
            </div>
          </div>
        </div>

        <!-- 2 选择服务 -->
        <div class="card blk">
          <div class="blk-h"><span class="no num">2</span><h2>选择服务方式</h2></div>
          <el-radio-group v-model="form.serviceType" class="types" @change="form.itemId = null">
            <el-radio-button :value="1">单独火化</el-radio-button>
            <el-radio-button :value="2">集体火化</el-radio-button>
            <el-radio-button :value="3">仅接送</el-radio-button>
          </el-radio-group>
          <p class="hint">{{ typeHint }}</p>

          <div class="items">
            <div v-for="it in items" :key="it.id" class="item" :class="{ on: form.itemId === it.id }" @click="form.itemId = it.id">
              <div class="ih">
                <b>{{ it.name }}</b>
                <span class="price num">{{ $money(it.price) }}</span>
              </div>
              <p>{{ it.description }}</p>
              <span class="dur"><Icon name="clock" :size="12" /> 约 {{ it.durationMin }} 分钟</span>
            </div>
          </div>
        </div>

        <!-- 3 填写信息 -->
        <div class="card blk">
          <div class="blk-h"><span class="no num">3</span><h2>上门信息</h2></div>
          <el-form :model="form" label-width="92px">
            <el-form-item label="上门时间" required>
              <el-date-picker v-model="form.appointTime" type="datetime" placeholder="选择到场时间"
                              value-format="YYYY-MM-DD HH:mm:00" :disabled-date="past" style="width:280px" />
              <span class="tip">当天可约，夜间也可安排</span>
            </el-form-item>
            <el-form-item label="上门地址" required>
              <el-input v-model="form.pickupAddress" placeholder="小区 / 楼栋 / 门牌，方便专员直接找到" maxlength="120" show-word-limit />
            </el-form-item>
            <el-form-item label="补充说明">
              <el-input v-model="form.remark" type="textarea" :rows="3" maxlength="200" show-word-limit
                        placeholder="家里有老人请轻声、有几件遗物要一起带走、希望留出告别时间…" />
            </el-form-item>
          </el-form>
        </div>
      </div>

      <!-- 右栏结算 -->
      <div class="right">
        <div class="card sum">
          <h3>预约摘要</h3>
          <div class="srow"><span>宠物</span><b>{{ curPet ? curPet.name : '未选择' }}</b></div>
          <div class="srow"><span>服务方式</span><b>{{ typeText(form.serviceType) }}</b></div>
          <div class="srow"><span>服务项目</span><b>{{ curItem ? curItem.name : typeText(form.serviceType) + ' · 标准' }}</b></div>
          <div class="srow"><span>上门时间</span><b>{{ form.appointTime ? $fmt(form.appointTime) : '未选择' }}</b></div>
          <div class="srow"><span>地址</span><b class="addr">{{ form.pickupAddress || '未填写' }}</b></div>
          <div class="total">
            <span>应付金额</span>
            <b class="price num">{{ $money(amount) }}</b>
          </div>
          <el-button type="primary" size="large" class="submit" :loading="saving" @click="submit">提交预约</el-button>
          <p class="fine">提交后专员会电话确认；服务完成后可在「我的订单」查看火化录像与骨灰编号。</p>
        </div>

        <div class="card promise">
          <h3>我们的承诺</h3>
          <div v-for="p in promises" :key="p" class="pr"><Icon name="check" :size="13" />{{ p }}</div>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { petApi, serviceApi, orderApi } from '@/api'

const route = useRoute()
const router = useRouter()

const pets = ref([])
const allItems = ref([])
const saving = ref(false)

const form = reactive({
  petId: null,
  serviceType: 1,
  itemId: null,
  appointTime: '',
  pickupAddress: '',
  remark: ''
})

const promises = [
  '独立炉位，不与陌生宠物混合',
  '全流程录像，交付时可回看',
  '骨灰编号唯一，可凭编号查询',
  '价格公开，下单即锁价不加收'
]

const HINT = {
  1: '独立炉位、单独装盒，全程录像，含市区接送与告别仪式（可选）。',
  2: '统一炉位、不保留骨灰，可参加每月集体追思会，费用更低。',
  3: '只负责上门接运与消毒，后续处理由你自行安排。'
}

const typeHint = computed(() => HINT[form.serviceType])
const items = computed(() => allItems.value.filter(i => i.serviceType === form.serviceType))
const curPet = computed(() => pets.value.find(p => p.id === form.petId) || null)
const curItem = computed(() => items.value.find(i => i.id === form.itemId) || null)
const amount = computed(() => {
  if (curItem.value) return curItem.value.price
  return form.serviceType === 1 ? 1880 : form.serviceType === 2 ? 680 : 260
})

function typeText(t) {
  return t === 1 ? '单独火化' : t === 2 ? '集体火化' : '仅接送'
}

function past(d) {
  const t = new Date()
  t.setHours(0, 0, 0, 0)
  return d.getTime() < t.getTime()
}

function go(p) {
  router.push(p)
}

function nextHour() {
  const d = new Date(Date.now() + 3600e3)
  const p = n => (n < 10 ? '0' + n : '' + n)
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())} ${p(d.getHours())}:00:00`
}

async function submit() {
  if (!form.petId) return ElMessage.warning('请选择要送别的宠物')
  if (!form.appointTime) return ElMessage.warning('请选择上门时间')
  if (!form.pickupAddress.trim()) return ElMessage.warning('请填写上门地址')
  saving.value = true
  try {
    const d = await orderApi.create({
      petId: form.petId,
      serviceType: form.serviceType,
      itemId: form.itemId,
      appointTime: form.appointTime,
      pickupAddress: form.pickupAddress,
      remark: form.remark
    })
    await ElMessageBox.alert(
      `订单号 ${d.orderNo}，应付 ${'¥' + Number(d.amount).toFixed(2)}。专员会在 30 分钟内电话与你确认到场时间。`,
      '预约已提交',
      { confirmButtonText: '查看订单', type: 'success' }
    )
    router.push('/portal/orders/' + d.id)
  } finally {
    saving.value = false
  }
}

onMounted(async () => {
  form.appointTime = nextHour()
  const [p, its] = await Promise.all([petApi.mine(), serviceApi.list()])
  pets.value = p || []
  allItems.value = its || []
  if (pets.value.length) form.petId = pets.value[0].id

  const want = Number(route.query.itemId)
  if (want) {
    const hit = allItems.value.find(i => i.id === want)
    if (hit) {
      form.serviceType = hit.serviceType
      form.itemId = hit.id
    }
  }
})
</script>

<style scoped>
.wrap { max-width: 1240px; margin: 0 auto; padding: 34px 24px 0; }
.head { display: flex; align-items: flex-end; gap: 20px; margin-bottom: 22px; }
.head h1 { font-size: 24px; font-weight: 600; letter-spacing: .5px; }
.head p { margin: 6px 0 0; color: var(--t2); font-size: 13px; }
.head .hot {
  margin-left: auto; font-size: 13px; color: var(--brand-d); background: var(--brand-l);
  border-radius: 999px; padding: 7px 14px; display: flex; align-items: center; gap: 6px;
}

.cols { display: grid; grid-template-columns: 1fr 330px; gap: 20px; align-items: start; }
.blk { margin-bottom: 18px; }
.blk-h { display: flex; align-items: center; gap: 10px; margin-bottom: 16px; }
.blk-h h2 { font-size: 16px; font-weight: 600; }
.blk-h .sp { flex: 1; }
.no {
  width: 24px; height: 24px; border-radius: 8px; background: var(--brand-l); color: var(--brand-d);
  font-size: 13px; font-weight: 600; display: grid; place-items: center;
}

/* 宠物选择 */
.pets { display: grid; grid-template-columns: repeat(2, 1fr); gap: 12px; }
.pet {
  display: flex; gap: 12px; padding: 12px; border-radius: 12px; border: 1.5px solid var(--line);
  cursor: pointer; position: relative; transition: .15s;
}
.pet:hover { border-color: #D9C7AC; }
.pet.on { border-color: var(--brand); background: #FDFAF5; }
.pet img { width: 62px; height: 62px; border-radius: 10px; object-fit: cover; background: var(--brand-l); flex: none; }
.pb { display: flex; flex-direction: column; gap: 2px; min-width: 0; }
.pb b { font-size: 14px; }
.pb .muted { font-size: 12px; }
.chk {
  position: absolute; right: 12px; top: 12px; width: 18px; height: 18px; border-radius: 50%;
  border: 1.5px solid var(--line); display: grid; place-items: center; color: transparent; background: #fff;
}
.pet.on .chk { background: var(--brand); border-color: var(--brand); color: #fff; }

/* 服务方式 */
.types :deep(.el-radio-button__inner) { padding: 9px 22px; border-radius: 10px; }
.types :deep(.el-radio-button) { margin-right: 10px; }
.types :deep(.el-radio-button__original-radio:checked + .el-radio-button__inner) {
  background: var(--brand); border-color: var(--brand); box-shadow: -1px 0 0 0 var(--brand);
}
.hint { color: var(--t2); font-size: 13px; margin: 12px 0 16px; }

.items { display: grid; grid-template-columns: repeat(2, 1fr); gap: 12px; }
.item { border: 1.5px solid var(--line); border-radius: 12px; padding: 14px 16px; cursor: pointer; transition: .15s; }
.item:hover { border-color: #D9C7AC; }
.item.on { border-color: var(--brand); background: #FDFAF5; }
.ih { display: flex; align-items: baseline; justify-content: space-between; gap: 10px; }
.ih b { font-size: 14px; }
.item p {
  color: var(--t2); font-size: 12.5px; line-height: 1.7; margin: 6px 0 8px;
  display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;
}
.dur { font-size: 12px; color: var(--t3); display: inline-flex; align-items: center; gap: 4px; }
.tip { margin-left: 12px; font-size: 12px; color: var(--t3); }

/* 右栏 */
.right { position: sticky; top: 88px; }
.sum h3, .promise h3 { font-size: 15px; font-weight: 600; margin-bottom: 14px; }
.srow { display: flex; justify-content: space-between; gap: 12px; font-size: 13px; padding: 7px 0; color: var(--t2); }
.srow b { color: var(--t1); font-weight: 500; text-align: right; }
.srow .addr { max-width: 170px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.total {
  border-top: 1px dashed var(--line); margin-top: 12px; padding-top: 14px;
  display: flex; align-items: baseline; justify-content: space-between;
}
.total .price { font-size: 24px; font-weight: 600; color: var(--brand-d); }
.submit { width: 100%; margin-top: 16px; }
.fine { font-size: 12px; color: var(--t3); line-height: 1.7; margin: 12px 0 0; }
.promise { margin-top: 16px; }
.pr { display: flex; align-items: center; gap: 8px; font-size: 13px; color: var(--t2); padding: 6px 0; }
.pr svg { color: var(--ok); }
</style>
