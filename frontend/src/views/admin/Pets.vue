<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-input v-model="q.keyword" placeholder="宠物名 / 品种" clearable @keyup.enter="load(1)" />
        <el-select v-model="q.species" placeholder="全部种类" clearable>
          <el-option v-for="d in species" :key="d.value" :label="d.label" :value="d.value" />
        </el-select>
        <el-button type="primary" @click="load(1)">查询</el-button>
        <el-button @click="reset">重置</el-button>
        <div style="flex:1"></div>
        <el-button type="primary" @click="openAdd"><Icon name="plus" :size="14" style="margin-right:4px" />建档</el-button>
      </div>

      <el-table :data="rows" v-loading="loading">
        <el-table-column label="照片" width="70">
          <template #default="{ row }"><img class="thumb" :src="row.photo" alt=""></template>
        </el-table-column>
        <el-table-column prop="name" label="宠物名" min-width="100">
          <template #default="{ row }"><b>{{ row.name }}</b></template>
        </el-table-column>
        <el-table-column label="种类 / 品种" min-width="150">
          <template #default="{ row }">{{ row.species }}<span v-if="row.breed"> · {{ row.breed }}</span></template>
        </el-table-column>
        <el-table-column prop="ownerName" label="宠主" min-width="90" />
        <el-table-column prop="ownerPhone" label="联系电话" min-width="120" />
        <el-table-column label="生日" min-width="110">
          <template #default="{ row }">{{ $fmtDate(row.birthDate) }}</template>
        </el-table-column>
        <el-table-column label="离世日期" min-width="110">
          <template #default="{ row }">{{ $fmtDate(row.passDate) }}</template>
        </el-table-column>
        <el-table-column label="体重" min-width="80" align="right">
          <template #default="{ row }">{{ row.weight ? row.weight + ' kg' : '—' }}</template>
        </el-table-column>
        <el-table-column prop="remark" label="备注" min-width="180" show-overflow-tooltip />
        <el-table-column label="操作" min-width="110" align="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button v-if="isAdmin" link type="danger" @click="remove(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>

      <div class="pager">
        <el-pagination background layout="total, sizes, prev, pager, next" :total="total"
                       :page-size="q.size" :current-page="q.page" :page-sizes="[10, 20, 50]"
                       @size-change="s => { q.size = s; load(1) }" @current-change="load" />
      </div>
    </div>

    <el-dialog v-model="dlg" :title="form.id ? '编辑宠物档案' : '新增宠物档案'" width="560px">
      <div style="display:grid;grid-template-columns:120px 1fr;gap:18px">
        <div>
          <el-upload class="up" :action="UPLOAD_URL" :headers="headers" :show-file-list="false"
                     accept="image/*" :on-success="onUpload">
            <img v-if="form.photo" :src="form.photo" class="up-img" alt="">
            <div v-else class="up-empty"><Icon name="plus" :size="18" /><span>上传照片</span></div>
          </el-upload>
        </div>
        <div>
          <el-form :model="form" label-width="80px">
            <el-form-item label="宠物名"><el-input v-model="form.name" /></el-form-item>
            <el-form-item label="种类">
              <el-select v-model="form.species" style="width:100%">
                <el-option v-for="d in species" :key="d.value" :label="d.label" :value="d.value" />
              </el-select>
            </el-form-item>
            <el-form-item label="品种"><el-input v-model="form.breed" /></el-form-item>
          </el-form>
        </div>
      </div>
      <el-form :model="form" label-width="80px" style="margin-top:6px">
        <div style="display:grid;grid-template-columns:1fr 1fr 1fr;gap:0 12px">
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
          <el-input v-model="form.remark" type="textarea" :rows="2" placeholder="遗物、性格、上门注意事项" />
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
import { ElMessage, ElMessageBox } from 'element-plus'
import Icon from '@/components/Icon.vue'
import { petApi, dictApi, UPLOAD_URL } from '@/api'
import { userState } from '@/store/user'

const rows = ref([])
const total = ref(0)
const loading = ref(false)
const q = reactive({ page: 1, size: 10, keyword: '', species: '' })
const species = ref([])
const isAdmin = computed(() => userState.user?.roleCode === 'admin')

const dlg = ref(false)
const form = reactive({ id: null, name: '', species: '犬', breed: '', birthDate: '', passDate: '', weight: null, photo: '', remark: '' })
const headers = computed(() => ({ Authorization: 'Bearer ' + localStorage.getItem('token') }))

async function load(page) {
  if (page) q.page = page
  loading.value = true
  try {
    const d = await petApi.list(q)
    rows.value = d.records || []
    total.value = d.total || 0
  } finally {
    loading.value = false
  }
}

function reset() {
  q.keyword = ''
  q.species = ''
  load(1)
}

function openAdd() {
  Object.assign(form, { id: null, name: '', species: '犬', breed: '', birthDate: '', passDate: '', weight: null, photo: '/uploads/seed/pet/02.jpg', remark: '' })
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, row)
  dlg.value = true
}

function onUpload(res) {
  if (res.code === 200) {
    form.photo = res.data.url
    ElMessage.success('上传成功')
  }
}

async function save() {
  if (!form.name) return ElMessage.warning('请填写宠物名')
  if (!form.passDate) return ElMessage.warning('请填写离世日期')
  if (form.id) await petApi.update(form.id, form)
  else await petApi.add(form)
  ElMessage.success('已保存')
  dlg.value = false
  load()
}

async function remove(row) {
  await ElMessageBox.confirm(`确认删除「${row.name}」的档案？`, '删除确认', { type: 'warning' })
  await petApi.remove(row.id)
  ElMessage.success('已删除')
  load()
}

onMounted(async () => {
  const d = await dictApi.all()
  species.value = d.species || []
  load(1)
})
</script>

<style scoped>
.thumb { width: 52px; height: 39px; border-radius: 7px; object-fit: cover; background: var(--brand-l); display: block; }
.pager { display: flex; justify-content: flex-end; margin-top: 16px; }
.up { width: 120px; height: 120px; border: 1px dashed #DED7CB; border-radius: 10px; display: grid; place-items: center; cursor: pointer; overflow: hidden; }
.up:hover { border-color: var(--brand); }
.up-img { width: 120px; height: 120px; object-fit: cover; }
.up-empty { display: flex; flex-direction: column; align-items: center; gap: 4px; color: var(--t3); font-size: 12px; }
</style>
