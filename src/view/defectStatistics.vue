<template>
  <main class="defect-page">
    <div class="page-heading">
      <RouterLink to="/">← 返回首页</RouterLink>
      <h1>缺陷统计详情</h1>
    </div>
    <LineDefectInsights expanded :total-production="totalProduction" />
  </main>
</template>

<script setup>
import { onBeforeUnmount, onMounted, ref } from 'vue';
import { getlineInfo } from '@/api/api/LargeScreenData';
import LineDefectInsights from './components/lineDefectInsights/index.vue';
import { normalizeMetrics } from './components/productionInsights/lineMetrics';

const totalProduction = ref(null);
let timer, disposed = false;

async function refreshProduction() {
  try {
    const response = await getlineInfo();
    if (disposed || !Array.isArray(response?.data)) return;
    const rows = normalizeMetrics(response.data).filter(row => row.production !== null);
    totalProduction.value = rows.length ? rows.reduce((total, row) => total + row.production, 0) : null;
  } catch {
    // Keep the last successful value while the production service reconnects.
  } finally {
    if (!disposed) timer = setTimeout(refreshProduction, 5000);
  }
}

onMounted(refreshProduction);
onBeforeUnmount(() => {
  disposed = true;
  clearTimeout(timer);
});
</script>

<style scoped>
.defect-page {
  position: fixed;
  inset: 0;
  overflow: auto;
  padding: 20PX;
  background: #061426;
  color: #d8eeff;
}
.page-heading { display: flex; align-items: center; gap: 16PX; margin-bottom: 14PX; }
.page-heading a { color: #9edfff; font-size: 18PX; font-weight: 700; white-space: nowrap; }
h1 { margin: 0; font-size: clamp(28PX, 2.4vw, 38PX); }
</style>
