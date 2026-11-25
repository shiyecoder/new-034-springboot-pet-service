<template>
  <div class="wrap">
    <div class="banner">
      <div class="bt">
        <h1>纪念页</h1>
        <p>给它留一页。写下想说的话，放几张照片，这里会一直保存，也可以分享给家人。</p>
      </div>
      <el-button type="primary" size="large" @click="openNew">为它开一页</el-button>
    </div>

    <div v-loading="loading" class="grid">
      <div v-for="m in rows" :key="m.id" class="card mc" @click="open(m)">
        <div class="cover">
          <img :src="m.cover || '/uploads/seed/memorial/01.jpg'" :alt="m.title">
          <span class="vis" :class="{ priv: m.visibility === 0 }">
            {{ m.visibility === 1 ? '公开' : '私密' }}
          </span>
        </div>
        <div class="mb">
          <div class="mt"><b>{{ m.petName }}</b><span class="muted">{{ m.breed }}</span></div>
          <p>{{ m.message || '还没有写下寄语' }}</p>
          <div class="mf">
            <span class="muted">{{ $fmtDate(m.createTime) }}</span>
            <span class="sp"></span>
            <span class="vc"><Icon name="heart" :size="12" /> {{ m.viewCount || 0 }}</span>
          </div>
        </div>
      </div>

      <div v-if="!loading && !rows.length" class="empty box">
        还没有纪念页。选一只宠物，写下第一段话吧。
      </div>
    </div>

    <div class="tips">
      <div class="tip"><Icon name="shield" :size="15" /><div><b>默认公开</b><p>公开的纪念页会出现在纪念墙上；设为私密后只有你自己能看。</p></div></div>
      <div class="tip"><Icon name="bell" :size="15" /><div><b>生日与忌日提醒</b><p>开启后，系统会在生日与离世周年当天生成的提醒里出现。</p></div></div>
      <div class="tip"><Icon name="photo" :size="15" /><div><b>照片长期保存</b><p>照片与文字随档案一起保存，服务结束后不会清理。</p></div></div>
    </div>

    <!-- 新建 -->
    <el-dialog v-model="dlg" title="为它开一个纪念页" width="620px">
      <el-form :model="form" label-width="86px">
        <el-form-item label="选择宠物">
          <el-select v-model="form.petId" placeholder="选择一只还没有纪念页的宠物" style="width:100%" @change="onPet">
            <el-option v-for="p in freePets" :key="p.id" :label="p.name + '（' + p.species + '）'" :value="p.id" />
          </el-select>
          <div v-if="!freePets.length" class="muted" style="font-size:12px;margin-top:6px">
            所有宠物都已有纪念页，可直接点卡片进去编辑。
          </div>
        </el-form-item>
        <el-form-item label="标题"><el-input v-model="form.title" maxlength="40" placeholder="例如：豆豆 的纪念页" /></el-form-item>
        <el-form-item label="想说的话">
          <el-input v-model="form.message" type="textarea" :rows="4" maxlength="300" show-word-limit
                    placeholder="写给它的一段话，会在纪念页主视觉下方展示" />
        </el-form-item>
        <el-form-item label="照片">
          <div class="upl">
            <div v-for="(ph, i) in form.photos" :key="i" class="up-item">
              <img :src="ph" alt="">
              <span class="del" @click="form.photos.splice(i, 1)"><Icon name="trash" :size="11" /></span>
            </div>
            <el-upload v-if="form.photos.length < 6" class="up-add" :action="UPLOAD_URL" :headers="headers"
                       :show-file-list="false" accept="image/*" :on-success="onUpload">
              <Icon name="plus" :size="18" />
              <span>{{ form.photos.length }}/6</span>
            </el-upload>
          </div>
        </el-form-item>
        <el-form-item label="可见范围">
          <el-radio-group v-model="form.visibility">
            <el-radio-button :value="1">公开</el-radio-button>
            <el-radio-button :value="0">仅自己</el-radio-button>
          </el-radio-group>
        </el-form-item>
        <el-form-item label="周年提醒">
          <el-switch v-model="form.anniversaryRemind" :active-value="1" :inactive-value="0" />
          <span class="muted" style="font-size:12px;margin-left:10px">生日与忌日当天生成提醒</span>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="save">创建纪念页</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { memorialApi, petApi, UPLOAD_URL } from '@/api'

const route = useRoute()
const router = useRouter()

const rows = ref([])
const pets = ref([])
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)

const form = reactive({ petId: null, title: '', message: '', photos: [], visibility: 1, anniversaryRemind: 1 })
const headers = computed(() => ({ Authorization: 'Bearer ' + localStorage.getItem('token') }))

const freePets = computed(() => {
  const used = new Set(rows.value.map(r => r.petId))
  return pets.value.filter(p => !used.has(p.id))
})

async function load() {
  loading.value = true
  try {
    const d = await memorialApi.list({ page: 1, size: 60 })
    rows.value = d.records || []
  } finally {
    loading.value = false
  }
}

function open(m) {
  router.push('/portal/memorial/' + m.petId)
}

function openNew() {
  Object.assign(form, {
    petId: freePets.value[0]?.id ?? null,
    title: '',
    message: '',
    photos: [],
    visibility: 1,
    anniversaryRemind: 1
  })
  onPet(form.petId)
  dlg.value = true
}

function onPet(id) {
  const p = pets.value.find(x => x.id === id)
  if (!p) return
  if (!form.title) form.title = p.name + ' 的纪念页'
  if (!form.photos.length && p.photo) form.photos = [p.photo]
}

function onUpload(res) {
  if (res.code === 200) form.photos.push(res.data.url)
}

async function save() {
  if (!form.petId) return ElMessage.warning('请选择宠物')
  if (!form.message.trim()) return ElMessage.warning('写一句话吧，哪怕只有一句')
  saving.value = true
  try {
    const d = await memorialApi.add({
      petId: form.petId,
      title: form.title,
      message: form.message,
      photos: form.photos,
      visibility: form.visibility,
      anniversaryRemind: form.anniversaryRemind
    })
    ElMessage.success('纪念页已创建')
    dlg.value = false
    router.push('/portal/memorial/' + form.petId)
  } finally {
    saving.value = false
  }
}

onMounted(async () => {
  const [p] = await Promise.all([petApi.mine()])
  pets.value = p || []
  await load()

  const want = Number(route.query.petId)
  if (want) {
    const exist = rows.value.find(r => r.petId === want)
    if (exist) router.push('/portal/memorial/' + want)
    else {
      openNew()
      form.petId = want
      onPet(want)
    }
  }
})
</script>

<style scoped>
.wrap { max-width: 1240px; margin: 0 auto; padding: 34px 24px 0; }

.banner {
  display: flex; align-items: center; gap: 20px; margin-bottom: 22px;
  background: linear-gradient(100deg, #FFFDF9 0%, #F2EADD 100%);
  border-radius: 16px; padding: 26px 28px;
}
.bt h1 { font-size: 24px; font-weight: 600; letter-spacing: .5px; }
.bt p { margin: 8px 0 0; color: var(--t2); font-size: 13px; max-width: 620px; line-height: 1.8; }
.banner .el-button { margin-left: auto; flex: none; }

.grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 18px; min-height: 120px; }
.mc { padding: 0; overflow: hidden; cursor: pointer; transition: .18s; }
.mc:hover { transform: translateY(-3px); box-shadow: var(--sh2); }
.cover { position: relative; }
.cover img { width: 100%; aspect-ratio: 3/2; object-fit: cover; display: block; background: var(--brand-l); }
.vis {
  position: absolute; right: 12px; top: 12px; font-size: 11.5px; padding: 2px 9px; border-radius: 999px;
  background: rgba(255, 255, 255, .92); color: var(--green);
}
.vis.priv { color: var(--t2); }
.mb { padding: 14px 16px 16px; }
.mt { display: flex; align-items: baseline; gap: 8px; margin-bottom: 8px; }
.mt b { font-size: 15px; }
.mt .muted { font-size: 12px; }
.mb p {
  margin: 0 0 12px; color: var(--t2); font-size: 13px; line-height: 1.75; min-height: 44px;
  display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;
}
.mf { display: flex; align-items: center; font-size: 12px; }
.mf .sp { flex: 1; }
.vc { color: var(--pink); display: inline-flex; align-items: center; gap: 4px; }

.tips { display: grid; grid-template-columns: repeat(3, 1fr); gap: 16px; margin-top: 26px; }
.tip { display: flex; gap: 10px; background: #fff; border-radius: 14px; box-shadow: var(--sh); padding: 16px 18px; }
.tip svg { color: var(--brand); flex: none; margin-top: 2px; }
.tip b { font-size: 13.5px; display: block; margin-bottom: 4px; }
.tip p { margin: 0; font-size: 12.5px; color: var(--t2); line-height: 1.7; }
.empty.box { grid-column: 1 / -1; background: #fff; border-radius: 14px; box-shadow: var(--sh); }

.upl { display: flex; flex-wrap: wrap; gap: 10px; }
.up-item { position: relative; width: 84px; height: 84px; border-radius: 10px; overflow: hidden; }
.up-item img { width: 100%; height: 100%; object-fit: cover; display: block; }
.up-item .del {
  position: absolute; right: 4px; top: 4px; width: 18px; height: 18px; border-radius: 50%;
  background: rgba(0, 0, 0, .5); color: #fff; display: grid; place-items: center; cursor: pointer;
}
.up-add {
  width: 84px; height: 84px; border: 1px dashed #DED7CB; border-radius: 10px;
  display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 2px;
  color: var(--t3); font-size: 11px; cursor: pointer;
}
.up-add:hover { border-color: var(--brand); color: var(--brand); }
</style>
