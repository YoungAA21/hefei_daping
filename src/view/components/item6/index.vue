<template>
  <div class="itemBodys2">
    <iTable :list="filteredList"></iTable>
  </div>
</template>

<script>
import iTable from './iTable.vue'

export default {
  props: {
    lineData: {
      type: Array,
      default: () => []
    }
  },
  name: "alarmList",
  data() {
    return {
      filteredList: []
    }
  },
  components: {iTable},
  watch: {
    lineData: {
      immediate: true,
      handler([line]) {
        if (!line) return;
        this.filteredList = [...this.filteredList, {
          line: line.line,
          metricCollector: line.metricCollector,
          production: line.production,
          rejectionrate: line.rejectionrate,
          getTime: this.getCurrentTime()
        }].slice(-10);
      }
    }
  },
  methods: {
    // 获取当前时间，精确到秒
    getCurrentTime() {
      const now = new Date();
      const year = now.getFullYear();
      const month = String(now.getMonth() + 1).padStart(2, '0');
      const day = String(now.getDate()).padStart(2, '0');
      const hours = String(now.getHours()).padStart(2, '0');
      const minutes = String(now.getMinutes()).padStart(2, '0');
      const seconds = String(now.getSeconds()).padStart(2, '0');
      return `${year}-${month}-${day} ${hours}:${minutes}:${seconds}`;
    },

  },
}
</script>
<style lang="scss" scoped>
.itemBodys2 {
  position: relative;
  width: 100%;
  height: calc(100% - 20px);
  margin-top: 10px;
}
</style>