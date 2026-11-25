<template>
  <div class="md" v-loading="loading">
    <!-- 主视觉 -->
    <section class="hero">
      <img class="bg" :src="m.cover || '/uploads/seed/memorial/01.jpg'" :alt="m.petName">
      <div class="veil"></div>
      <div class="wrap hin">
        <div class="hl">
          <span class="years">{{ yearsText }}</span>
          <h1>{{ m.petName }}</h1>
          <p class="sub">{{ m.species }}<template v-if="m.breed"> · {{ m.breed }}</template></p>
          <p class="dates">{{ $fmtDate(m.birthDate) }} — {{ $fmtDate(m.passDate) }}</p>
        </div>
        <div class="hactions">
          <el-button class="ebtn" @click="openEdit"><Icon name="edit" :size="13" style="margin-right:5px" />编辑纪念页</el-button>
          <router-link to="/portal/memorial" class="back">返回列表</router-link>
        </div>
      </div>
    </section>

    <div class="wrap body">
      <div class="left">
        <!-- 寄语 -->
        <div class="card letter">
          <div class="quote">“</div>
          <h2>{{ m.title }}</h2>
          <p class="msg">{{ m.message || '还没有写下寄语。' }}</p>
          <div class="sign">—— {{ m.ownerName || '主人' }} · {{ $fmtDate(m.createTime) }}</div>
        </div>

        <!-- 相册 -->
        <div class="card sec">
          <div class="card-h"><h2>相册</h2><div class="sp"></div>
            <span class="muted" style="font-size:12.5px">{{ photos.length }} 张</span>
          </div>
          <div class="album">
            <div v-for="(p, i) in photos" :key="i" class="ph" @click="preview(i)">
              <img :src="p" :alt="m.petName + ' 的照片 ' + (i + 1)">
            </div>
            <div v-if="!photos.length" class="empty small">还没有照片</div>
          </div>
        </div>

        <!-- 最后的日子 -->
        <div class="card sec" v-if="m.orderNo">
          <div class="card-h"><h2>最后的日子</h2><div class="sp"></div>
            <span class="muted mono" style="font-size:12px">{{ m.orderNo }}</span>
          </div>
          <div class="tl">
            <div class="tn done"><span class="d"></span><b>专员接单</b><span>{{ $fmt(m.acceptTime) }}</span></div>
            <div class="tn" :class="{ done: m.pickupTime }"><span class="d"></span><b>上门接送</b><span>{{ m.pickupTime ? $fmt(m.pickupTime) : '待进行' }}</span></div>
            <div class="tn" :class="{ done: m.finishTime }"><span class="d"></span><b>火化与交付</b><span>{{ m.finishTime ? $fmt(m.finishTime) : '待进行' }}</span></div>
          </div>
        </div>
      </div>

      <div class="right">
        <div class="card">
          <div class="pf">
            <img :src="m.petPhoto || m.cover || '/uploads/seed/pet/01.jpg'" :alt="m.petName">
            <div>
              <b>{{ m.petName }}</b>
              <span class="muted">{{ m.species }} · {{ m.breed }}</span>
            </div>
          </div>
          <div class="kv">
            <div><span>生日</span><b>{{ $fmtDate(m.birthDate) }}</b></div>
            <div><span>离世</span><b>{{ $fmtDate(m.passDate) }}</b></div>
            <div><span>陪伴</span><b>{{ m.companionText || yearsText }}</b></div>
            <div><span>到访</span><b>{{ m.viewCount || 0 }} 次</b></div>
            <div><span>可见</span><b>{{ m.visibility === 1 ? '公开' : '仅自己' }}</b></div>
            <div><span>提醒</span><b>{{ m.anniversaryRemind === 1 ? '已开启' : '已关闭' }}</b></div>
          </div>
          <el-button class="wbtn" @click="openEdit">编辑内容</el-button>
          <el-button class="wbtn" @click="$router.push('/portal/goods')">定制一件纪念品</el-button>
        </div>

        <div class="card sec note">
          <div class="card-h"><h2>关于纪念页</h2></div>
          <p>公开的纪念页会出现在首页纪念墙上，其他人只能看到照片与寄语，看不到你的姓名与联系方式。设为私密后，只有你自己能打开。</p>
        </div>
      </div>
    </div>

    <!-- 编辑 -->
    <el-dialog v-model="dlg" title="编辑纪念页" width="620px">
      <el-form :model="form" label-width="86px">
        <el-form-item label="标题"><el-input v-model="form.title" maxlength="40" /></el-form-item>
        <el-form-item label="寄语">
          <el-input v-model="form.message" type="textarea" :rows="5" maxlength="300" show-word-limit />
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
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dlg = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="save">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { memorialApi, UPLOAD_URL } from '@/api'

const route = useRoute()
const router = useRouter()

const m = ref({})
const loading = ref(false)
const saving = ref(false)
const dlg = ref(false)

const form = reactive({ title: '', message: '', photos: [], visibility: 1, anniversaryRemind: 1 })
const headers = computed(() => ({ Authorization: 'Bearer ' + localStorage.getItem('token') }))
const photos = computed(() => m.value.photos || [])

const yearsText = computed(() => {
  if (m.value.companionText) return '陪伴 ' + m.value.companionText
  const b = m.value.birthDate
  const p = m.value.passDate
  if (!b || !p) return '纪念页'
  const mo = (new Date(p.replace(/-/g, '/')) - new Date(b.replace(/-/g, '/'))) / 2629800000
  return `陪伴 ${Math.floor(mo / 12)} 年 ${Math.round(mo % 12)} 个月`
})

async function load() {
  loading.value = true
  try {
    m.value = await memorialApi.byPet(route.params.petId)
  } catch (e) {
    ElMessage.warning('该纪念页不存在或已设为私密')
    router.replace('/portal/memorial')
  } finally {
    loading.value = false
  }
}

function openEdit() {
  Object.assign(form, {
    title: m.value.title || '',
    message: m.value.message || '',
    photos: [...photos.value],
    visibility: m.value.visibility ?? 1,
    anniversaryRemind: m.value.anniversaryRemind ?? 1
  })
  dlg.value = true
}

function onUpload(res) {
  if (res.code === 200) form.photos.push(res.data.url)
}

async function save() {
  saving.value = true
  try {
    await memorialApi.update(m.value.id, {
      title: form.title,
      message: form.message,
      photos: form.photos,
      visibility: form.visibility,
      anniversaryRemind: form.anniversaryRemind
    })
    ElMessage.success('已保存')
    dlg.value = false
    load()
  } finally {
    saving.value = false
  }
}

function preview(i) {
  const el = document.querySelectorAll('.album .ph')[i]
  if (el) el.scrollIntoView({ behavior: 'smooth', block: 'nearest' })
}

onMounted(load)
</script>

<style scoped>
.wrap { max-width: 1100px; margin: 0 auto; padding: 0 24px; }
.md { padding-bottom: 10px; }

/* 主视觉 */
.hero { position: relative; height: 380px; overflow: hidden; background: var(--green-d); }
.hero .bg { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; filter: saturate(.92); }
.hero .veil {
  position: absolute; inset: 0;
  background: linear-gradient(180deg, rgba(31, 51, 47, .32) 0%, rgba(31, 51, 47, .78) 100%);
}
.hin { position: relative; height: 100%; display: flex; align-items: flex-end; padding-bottom: 34px; gap: 20px; }
.hl { color: #fff; }
.years {
  display: inline-block; font-size: 12px; padding: 4px 12px; border-radius: 999px;
  background: rgba(255, 255, 255, .16); border: 1px solid rgba(255, 255, 255, .24); margin-bottom: 12px;
}
.hl h1 { font-size: 40px; font-weight: 600; letter-spacing: 3px; line-height: 1.2; }
.sub { margin: 8px 0 4px; font-size: 14px; color: rgba(255, 255, 255, .84); }
.dates { margin: 0; font-size: 13px; color: rgba(255, 255, 255, .62); letter-spacing: .5px; }
.hactions { margin-left: auto; display: flex; flex-direction: column; align-items: flex-end; gap: 10px; }
.ebtn { background: rgba(255, 255, 255, .92) !important; border: 0 !important; color: var(--green-d) !important; }
.back { font-size: 12.5px; color: rgba(255, 255, 255, .72); }
.back:hover { color: #fff; }

/* 正文 */
.body { display: grid; grid-template-columns: 1fr 300px; gap: 18px; margin-top: -28px; position: relative; align-items: start; }
.sec { margin-top: 16px; }
.letter { padding: 30px 34px 26px; position: relative; }
.quote { font-size: 54px; line-height: 1; color: var(--brand-l); font-family: Georgia, serif; }
.letter h2 { font-size: 19px; font-weight: 600; margin: 4px 0 14px; }
.msg { font-size: 15px; line-height: 2.05; color: var(--t1); margin: 0 0 18px; white-space: pre-wrap; }
.sign { text-align: right; font-size: 13px; color: var(--t3); }

.album { display: grid; grid-template-columns: repeat(3, 1fr); gap: 12px; }
.ph { border-radius: 12px; overflow: hidden; background: var(--brand-l); }
.ph img { width: 100%; aspect-ratio: 4/3; object-fit: cover; display: block; transition: .25s; }
.ph:hover img { transform: scale(1.04); }
.empty.small { padding: 24px 0; font-size: 13px; grid-column: 1 / -1; }

.tl { padding: 4px 2px; }
.tn { display: flex; align-items: center; gap: 12px; padding: 9px 0; font-size: 13px; position: relative; padding-left: 20px; }
.tn .d {
  position: absolute; left: 0; top: 15px; width: 8px; height: 8px; border-radius: 50%;
  background: #fff; border: 2px solid var(--line);
}
.tn.done .d { background: var(--brand); border-color: var(--brand); }
.tn b { font-weight: 500; color: var(--t2); min-width: 82px; }
.tn.done b { color: var(--t1); }
.tn span:last-child { color: var(--t3); font-size: 12.5px; }

/* 右栏 */
.pf { display: flex; gap: 12px; padding-bottom: 14px; border-bottom: 1px dashed var(--line); }
.pf img { width: 56px; height: 56px; border-radius: 50%; object-fit: cover; background: var(--brand-l); }
.pf div { display: flex; flex-direction: column; gap: 2px; justify-content: center; }
.pf b { font-size: 15px; }
.pf .muted { font-size: 12px; }
.kv { display: grid; grid-template-columns: 1fr 1fr; gap: 12px 14px; padding: 16px 0 4px; }
.kv > div { display: flex; flex-direction: column; gap: 2px; }
.kv span { font-size: 12px; color: var(--t3); }
.kv b { font-size: 13.5px; font-weight: 500; }
.wbtn { width: 100%; margin: 10px 0 0; }
.note p { margin: 0; font-size: 12.5px; color: var(--t2); line-height: 1.85; }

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
