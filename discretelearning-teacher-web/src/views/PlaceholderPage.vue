<template>
  <div class="page-card">
    <div class="page-header">
      <h2>{{ title }}</h2>
      <p>{{ description }}</p>
    </div>

    <el-card shadow="never">
      <el-empty :description="`${title} 页面骨架已就绪，后续可继续接入真实业务表格、表单和接口。`" />
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { useRoute } from 'vue-router'

const route = useRoute()

const title = computed(() => String(route.meta.title ?? '教师功能页面'))
const description = computed(() => String(route.meta.description ?? '当前阶段先完成后台基础框架和路由布局。'))
</script>

<style scoped>
.page-card {
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.page-header h2 {
  margin: 0;
  font-size: 24px;
  color: #1f2937;
}

.page-header p {
  margin: 8px 0 0;
  color: #6b7280;
}
</style>
