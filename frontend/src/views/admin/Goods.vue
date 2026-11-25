<template>
  <div>
    <div class="card">
      <div class="filters">
        <el-input v-model="q.keyword" placeholder="纪念品名称" clearable @keyup.enter="load" />
        <el-select v-model="q.category" placeholder="全部分类" clearable>
          <el-option v-for="d in categories" :key="d.value" :label="d.label" :value="d.value" />
        </el-select>
        <el-button type="primary" @click="load">查询</el-button>
        <div style="flex:1"></div>
        <el-button type="primary" @click="openAdd"><Icon name="plus" :size="14" style="margin-right:4px" />新增纪念品</el-button>
      </div>

      <el-table :data="rows" v-loading="loading">
        <el-table-column label="图片" width="80">
          <template #default="{ row }"><img class="thumb" :src="row.cover" alt=""></template>
        </el-table-column>
        <el-table-column prop="name" label="名称" min-width="180" />
        <el-table-column prop="category" label="分类" min-width="110" />
        <el-table-column label="价格" min-width="100" align="right">
          <template #default="{ row }"><span class="mono">{{ $money(row.price) }}</span></template>
        </el-table-column>
        <el-table-column prop="stock" label="库存" min-width="80" align="right" />
        <el-table-column prop="sales" label="销量" min-width="80" align="right" />
        <el-table-column prop="description" label="说明" min-width="240" show-overflow-tooltip />
        <el-table-column label="状态" min-width="90">
          <template #default="{ row }">
            <el-tag :type="row.status === 1 ? 'success' : 'info'" effect="light" round>
              {{ row.status === 1 ? '上架' : '下架' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" min-width="120" align="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="danger" @click="remove(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </div>

    <el-dialog v-model="dlg" :title="form.id ? '编辑纪念品' : '新增纪念品'" width="540px">
      <div style="display:grid;grid-template-columns:110px 1fr;gap:16px">
        <el-upload :action="UPLOAD_URL" :headers="headers" :show-file-list="false" accept="image/*" :on-success="onUpload">
          <img v-if="form.cover" :src="form.cover" class="up-img" alt="">
          <div v-else class="up-empty"><Icon name="plus" :size="18" /><span>上传图片</span></div>
        </el-upload>
        <el-form :model="form" label-width="70px">
          <el-form-item label="名称"><el-input v-model="form.name" /></el-form-item>
          <el-form-item label="分类">
            <el-select v-model="form.category" style="width:100%">
              <el-option v-for="d in categories" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </el-form-item>
        </el-form>
      </div>
      <el-form :model="form" label-width="70px" style="margin-top:10px">
        <div style="display:grid;grid-template-columns:1fr 1fr 1fr;gap:0 12px">
          <el-form-item label="价格"><el-input-number v-model="form.price" :min="0" :precision="2" style="width:100%" /></el-form-item>
          <el-form-item label="库存"><el-input-number v-model="form.stock" :min="0" style="width:100%" /></el-form-item>
          <el-form-item label="状态">
            <el-switch v-model="form.status" :active-value="1" :inactive-value="0" active-text="上架" />
          </el-form-item>
        </div>
        <el-form-item label="说明"><el-input v-model="form.description" type="textarea" :rows="2" /></el-form-item>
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
import { goodsApi, dictApi, UPLOAD_URL } from '@/api'

const rows = ref([])
const all = ref([])
const loading = ref(false)
const q = reactive({ keyword: '', category: '' })
const categories = ref([])

const dlg = ref(false)
const form = reactive({ id: null, name: '', category: '骨灰饰品', price: 0, stock: 0, status: 1, cover: '', description: '' })
const headers = computed(() => ({ Authorization: 'Bearer ' + localStorage.getItem('token') }))

async function load() {
  loading.value = true
  try {
    all.value = await goodsApi.list({})
    rows.value = all.value.filter(i =>
      (!q.keyword || i.name.includes(q.keyword)) && (!q.category || i.category === q.category))
  } finally {
    loading.value = false
  }
}

function openAdd() {
  Object.assign(form, { id: null, name: '', category: '骨灰饰品', price: 0, stock: 0, status: 1, cover: '/uploads/seed/goods/02.jpg', description: '' })
  dlg.value = true
}

function openEdit(row) {
  Object.assign(form, row)
  dlg.value = true
}

function onUpload(res) {
  if (res.code === 200) form.cover = res.data.url
}

async function save() {
  if (!form.name) return ElMessage.warning('请填写名称')
  if (form.id) await goodsApi.update(form.id, form)
  else await goodsApi.add(form)
  ElMessage.success('已保存')
  dlg.value = false
  load()
}

async function remove(row) {
  await ElMessageBox.confirm(`确认删除「${row.name}」？`, '删除确认', { type: 'warning' })
  await goodsApi.remove(row.id)
  ElMessage.success('已删除')
  load()
}

onMounted(async () => {
  const d = await dictApi.all()
  categories.value = d.goodsCategory || []
  load()
})
</script>

<style scoped>
.thumb { width: 56px; height: 42px; border-radius: 7px; object-fit: cover; display: block; background: var(--brand-l); }
.up-img { width: 110px; height: 110px; border-radius: 10px; object-fit: cover; }
.up-empty { width: 110px; height: 110px; border: 1px dashed #DED7CB; border-radius: 10px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 4px; color: var(--t3); font-size: 12px; }
</style>
