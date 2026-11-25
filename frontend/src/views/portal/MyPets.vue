<template>
  <div class="wrap">
    <div class="head">
      <div>
        <h1>我的宠物</h1>
        <p>档案里的品种、体重与遗物说明会同步给上门专员，写清楚能让他们准备得更周到。</p>
      </div>
      <el-button type="primary" @click="openAdd"><Icon name="plus" :size="14" style="margin-right:4px" />新建档案</el-button>
    </div>

    <div v-loading="loading" class="grid">
      <div v-for="p in pets" :key="p.id" class="pcard pet">
        <div class="pi">
          <img :src="p.photo" :alt="p.name">
          <span class="sp">{{ p.species }}</span>
        </div>
        <div class="b">
          <div class="pn">
            <b>{{ p.name }}</b>
            <span class="muted">{{ p.breed || '品种未填' }}</span>
          </div>
          <div class="meta">
            <div><span>生日</span>{{ $fmtDate(p.birthDate) }}</div>
            <div><span>离世</span>{{ $fmtDate(p.passDate) }}</div>
            <div><span>体重</span>{{ p.weight ? p.weight + ' kg' : '—' }}</div>
            <div><span>陪伴</span>{{ years(p.birthDate, p.passDate) }}</div>
          </div>
          <p class="rk">{{ p.remark || '暂无备注' }}</p>
          <div class="ops">
            <el-button link type="primary" @click="openMemorial(p)">纪念页</el-button>
            <el-button link type="primary" @click="openEdit(p)">编辑</el-button>
            <el-button link type="danger" @click="remove(p)">删除</el-button>
          </div>
        </div>
      </div>

      <div v-if="!loading && !pets.length" class="empty full">
        还没有宠物档案。<br>建一份档案，预约时可以一键选择，专员也能提前知道要准备什么。
      </div>
    </div>

    <el-dialog v-model="dlg" :title="form.id ? '编辑宠物档案' : '新建宠物档案'" width="580px">
      <div class="df">
        <el-upload class="up" :action="UPLOAD_URL" :headers="headers" :show-file-list="false"
                   accept="image/*" :on-success="onUpload">
          <img v-if="form.photo" :src="form.photo" class="up-img" alt="">
          <div v-else class="up-empty"><Icon name="photo" :size="18" /><span>上传照片</span></div>
        </el-upload>
        <div class="df-r">
          <el-form :model="form" label-width="76px">
            <el-form-item label="名字"><el-input v-model="form.name" placeholder="它叫什么" /></el-form-item>
            <el-form-item label="种类">
              <el-select v-model="form.species" style="width:100%">
                <el-option v-for="d in species" :key="d.value" :label="d.label" :value="d.value" />
              </el-select>
            </el-form-item>
            <el-form-item label="品种"><el-input v-model="form.breed" placeholder="金毛寻回犬 / 英短 / 田园猫" /></el-form-item>
          </el-form>
        </div>
      </div>
      <el-form :model="form" label-width="76px">
        <div class="three">
          <el-form-item label="生日">
            <el-date-picker v-model="form.birthDate" type="date" value-format="YYYY-MM-DD" style="width:100%" />
          </el-form-item>
          <el-form-item label="离世日期">
            <el-date-picker v-model="form.passDate" type="date" value-format="YYYY-MM-DD" style="width:100%" />
          </el-form-item>
          <el-form-item label="体重kg">
            <el-input-number v-model="form.weight" :min="0" :precision="1" :step="0.1" style="width:100%" />
          </el-form-item>
        </div>
        <el-form-item label="备注">
          <el-input v-model="form.remark" type="textarea" :rows="2" maxlength="120" show-word-limit
                    placeholder="遗物、性格、上门注意事项" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" @click="save">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { petApi, dictApi, memorialApi, UPLOAD_URL } from '@/api'

const router = useRouter()
const pets = ref([])
const loading = ref(false)
const species = ref([])
const dlg = ref(false)

const form = reactive({ id: null, name: '', species: '犬', breed: '', birthDate: '', passDate: '', weight: null, photo: '', remark: '' })
const headers = computed(() => ({ Authorization: 'Bearer ' + localStorage.getItem('token') }))

function years(b, p) {
  if (!b || !p) return '—'
  const m = (new Date(p.replace(/-/g, '/')) - new Date(b.replace(/-/g, '/'))) / 2629800000
  const y = Math.floor(m / 12)
  return y > 0 ? `${y} 年 ${Math.round(m % 12)} 个月` : `${Math.round(m)} 个月`
}

async function load() {
  loading.value = true
  try {
    pets.value = (await petApi.mine()) || []
  } finally {
    loading.value = false
  }
}

function openAdd() {
  Object.assign(form, {
    id: null, name: '', species: '犬', breed: '', birthDate: '', passDate: '',
    weight: null, photo: '/uploads/seed/pet/04.jpg', remark: ''
  })
  dlg.value = true
}

function openEdit(p) {
  Object.assign(form, p)
  dlg.value = true
}

function onUpload(res) {
  if (res.code === 200) {
    form.photo = res.data.url
    ElMessage.success('上传成功')
  }
}

async function save() {
  if (!form.name.trim()) return ElMessage.warning('请填写宠物名字')
  if (!form.passDate) return ElMessage.warning('请填写离世日期')
  if (form.id) await petApi.update(form.id, form)
  else await petApi.add(form)
  ElMessage.success('已保存')
  dlg.value = false
  load()
}

async function remove(p) {
  await ElMessageBox.confirm(`确认删除「${p.name}」的档案？纪念页与订单不受影响。`, '删除确认', { type: 'warning' })
  await petApi.remove(p.id)
  ElMessage.success('已删除')
  load()
}

/** 有纪念页直接进阅读页，没有就去纪念页列表新建 */
async function openMemorial(p) {
  try {
    await memorialApi.byPet(p.id)
    router.push('/portal/memorial/' + p.id)
  } catch (e) {
    router.push({ path: '/portal/memorial', query: { petId: p.id } })
  }
}

onMounted(async () => {
  const d = await dictApi.all()
  species.value = d.species || []
  load()
})
</script>

<style scoped>
.wrap { max-width: 1240px; margin: 0 auto; padding: 34px 24px 0; }
.head { display: flex; align-items: flex-end; gap: 20px; margin-bottom: 22px; }
.head h1 { font-size: 24px; font-weight: 600; letter-spacing: .5px; }
.head p { margin: 6px 0 0; color: var(--t2); font-size: 13px; }
.head .el-button { margin-left: auto; }

.grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 18px; min-height: 120px; }
.full { grid-column: 1 / -1; background: #fff; border-radius: 14px; box-shadow: var(--sh); }

.pi { position: relative; }
.pi img { width: 100%; aspect-ratio: 4/3; object-fit: cover; display: block; background: var(--brand-l); }
.pi .sp {
  position: absolute; left: 12px; top: 12px; font-size: 12px; padding: 3px 10px;
  border-radius: 999px; background: rgba(255, 255, 255, .92); color: var(--green-d);
}
.pn { display: flex; align-items: baseline; gap: 8px; margin-bottom: 10px; }
.pn b { font-size: 16px; }
.pn .muted { font-size: 12px; }
.meta { display: grid; grid-template-columns: 1fr 1fr; gap: 6px 12px; margin-bottom: 10px; }
.meta div { font-size: 12.5px; color: var(--t1); }
.meta span { color: var(--t3); margin-right: 6px; }
.rk {
  margin: 0 0 12px; font-size: 12.5px; color: var(--t2); line-height: 1.7; min-height: 42px;
  display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;
}
.ops { border-top: 1px solid var(--line); padding-top: 10px; display: flex; gap: 4px; }

.df { display: grid; grid-template-columns: 120px 1fr; gap: 18px; }
.df-r { min-width: 0; }
.up { width: 120px; height: 120px; border: 1px dashed #DED7CB; border-radius: 10px; display: grid; place-items: center; cursor: pointer; overflow: hidden; }
.up:hover { border-color: var(--brand); }
.up-img { width: 120px; height: 120px; object-fit: cover; }
.up-empty { display: flex; flex-direction: column; align-items: center; gap: 4px; color: var(--t3); font-size: 12px; }
.three { display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 0 12px; }
</style>
