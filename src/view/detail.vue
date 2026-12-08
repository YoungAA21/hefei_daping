<template>
  <div class="container">
    <div class="screen-grid"></div>
    <div class="screen-ring ring-left"></div>
    <div class="screen-ring ring-right"></div>
    <div class="top">
      <div class="back-button" @click="goBack">
        <i class="icon-back"></i>
        返回首页
      </div>
      <top name="产线详情" class="wow fadeInDown" data-wow-delay="0.2s"></top>
    </div>
    <div class="home">
      <div class="detail-halo"></div>
      <div class="detail-platform"></div>
      <div class="machine">
        <div class="machine-frame"></div>
        <div class="machine-illustration">
          <img class="machine_img" :src="machineImg" alt="产线设备">
          <button
              v-for="marker in inspectionMarkers"
              :key="marker.label"
              type="button"
              class="inspection-marker"
              :class="[
                'label-' + marker.labelPosition,
                { 'is-active': marker.point && currentPoint === (marker.point.key || marker.point.point) }
              ]"
              :style="{ left: marker.left, top: marker.top }"
              :disabled="!marker.point"
              :title="marker.point ? marker.label : marker.label + '暂未接入'"
              @click="showPop(marker.point, $event)"
          >
            <span class="marker-dot" aria-hidden="true"></span>
            <span class="marker-label">
              <strong>{{ marker.label.slice(0, -2) }}</strong>
              <span>检测</span>
            </span>
          </button>
        </div>
      </div>
    </div>
    <div class="data">
      <detailInsights :line-data="filteredList" :line-id="routeLine" />
    </div>
    <pop ref="pop" :lineData="currentLineData" :point-key="currentPoint" @close="currentPoint = ''"></pop>
  </div>
</template>

<script>
import { lineKey } from "@/api/lineInfoData.js";
import {getlineInfo} from "@/api/api/LargeScreenData.js";
import top from "./components/top/index.vue";
import detailInsights from "./components/detailInsights/index.vue";
// 导入图片
import machineImg from "../assets/image/machine_detail.png";
import pop from "@/components/pop/index.vue";

// 坐标以设备原图为基准，包含图像的透明边缘。
const inspectionLayout = [
  { label: '条外观检测', left: '5%', top: '31.5%', labelPosition: 'left' },
  { label: '盒透明检测', left: '74%', top: '67.5%', labelPosition: 'below' },
  { label: '盒商标检测', left: '91.5%', top: '66%', labelPosition: 'below' },
  { label: '烟包内部检测', left: '102.5%', top: '65.5%', labelPosition: 'below-right' }
];

const cartonLabelPattern = /^(?:(?:内道|内岛)?商标纸|盒商标)(?:检测)?$/;

export default {
  data() {
    return {
      filteredList: [],
      isLineDataLoading: false,
      highlightTimer: null,
      dataInterval: null,
      currentPop: null,
      currentMachhine: null,
      currentPoint: '',
      routeLine: '',
      currentLineData: null,   // 存储实时更新的产线数据
      machineImg: machineImg,
    }
  },
  components: {
    pop,
    top,
    detailInsights,
  },
  beforeUnmount() {
    if (this.highlightTimer) {
      clearInterval(this.highlightTimer);
    }
    if (this.dataInterval) {
      clearInterval(this.dataInterval);
    }
  },
  created() {
    this.routeLine = lineKey(this.$route.query.line);
    if (!this.routeLine && typeof this.$route.query.lineData === 'string') {
      try {
        this.routeLine = lineKey(JSON.parse(this.$route.query.lineData)?.line);
      } catch (error) {
        console.error('解析产线数据失败:', error);
      }
    }
  },
  computed: {
    inspectionMarkers() {
      const cartonLabelPoint = this.currentLineData?.points?.find(point =>
        [point.pcName, point.point].some(name => cartonLabelPattern.test(name?.trim() ?? ''))
      );
      return inspectionLayout.map(marker => ({
        ...marker,
        point: marker.label === '盒商标检测' ? cartonLabelPoint : undefined
      }));
    }
  },
  methods: {
    // 返回首页
    goBack() {
      this.$router.push('/');
    },

    async getLineData() {
      if (!this.routeLine || this.isLineDataLoading) return;
      this.isLineDataLoading = true;
      try {
        const { data } = await getlineInfo();
        this.filteredList = data.filter(item => item.line === this.routeLine);
        this.currentLineData = this.filteredList[0] ?? { line: this.routeLine };
      } catch (error) {
        console.error('获取产线数据失败:', error);
      } finally {
        this.isLineDataLoading = false;
      }
    },

    // 点击产线显示pop
    showPop(point, event) {
      if (!point) return;
      this.currentPoint = point.key || point.point;
      // 获取位置信息
      const machineElement = event?.currentTarget;
      if (!machineElement) return;
      const rect = machineElement.getBoundingClientRect();
      // 直接显示新的 pop，不需要延迟
      this.$refs.pop.getShow({
        title: this.currentLineData ? `高${this.currentLineData.line.replace('gao', '')}产线` : '产线详情',
        position: {
          top: rect.top + window.scrollY + rect.height / 2 - 80,
          left: rect.right + window.scrollX + 50
        }
      });
    },

    // 进入全屏
    // enterFullscreen() {
    //   // 尝试使用全屏 API
    //   const element = document.documentElement;
    //
    //   if (element.requestFullscreen) {
    //     element.requestFullscreen().catch(err => {
    //       console.log('自动全屏失败，尝试模拟 F11:', err);
    //       this.simulateF11();
    //     });
    //   } else {
    //     this.simulateF11();
    //   }
    // },
    //
    // simulateF11() {
    //   try {
    //     // 创建 F11 按键事件
    //     const f11Event = new KeyboardEvent('keydown', {
    //       key: 'F11',
    //       code: 'F11',
    //       keyCode: 122,
    //       which: 122,
    //       bubbles: true,
    //       cancelable: true
    //     });
    //     document.dispatchEvent(f11Event);
    //     // 也可以尝试直接调用浏览器全屏
    //     if (document.documentElement.webkitRequestFullscreen) {
    //       document.documentElement.webkitRequestFullscreen();
    //     }
    //   } catch (error) {
    //     console.log('模拟 F11 失败:', error);
    //   }
    // },
    //
    // checkFullscreen() {
    //   return !!(
    //       document.fullscreenElement ||
    //       document.webkitFullscreenElement ||
    //       document.msFullscreenElement
    //   );
    // },
  },
  mounted() {
    // setTimeout(() => {
    //   if (!this.checkFullscreen()) {
    //     this.enterFullscreen();
    //   }
    // }, 50);
    this.getLineData();
    // 启动5秒定时请求
    this.dataInterval = setInterval(this.getLineData, 5000);
  },
}
</script>

<style lang="scss" scoped>
.container{
  width: 100vw;
  height: 100vh;
  position: relative;
  display: grid;
  grid-template-rows: 100px minmax(0, 1fr) 30vh;
  background:
      radial-gradient(circle at 20% 18%, rgba(0, 226, 255, 0.2), transparent 28%),
      radial-gradient(circle at 80% 68%, rgba(255, 204, 102, 0.12), transparent 25%),
      linear-gradient(135deg, #030816 0%, #071b34 45%, #06101f 100%);
  background-size: cover;
  overflow: hidden;
}
.container::after {
  content: '';
  position: absolute;
  inset: 0;
  pointer-events: none;
  background: url("../assets/bg.png") center / cover no-repeat;
  opacity: 0.42;
  mix-blend-mode: screen;
}
.screen-grid {
  position: absolute;
  inset: 0;
  pointer-events: none;
  background-image:
      linear-gradient(rgba(101, 213, 255, 0.07) 1px, transparent 1px),
      linear-gradient(90deg, rgba(101, 213, 255, 0.07) 1px, transparent 1px);
  background-size: 46px 46px;
  mask-image: linear-gradient(to bottom, transparent 0%, #000 16%, #000 82%, transparent 100%);
  z-index: 0;
}
.screen-ring {
  position: absolute;
  border-radius: 50%;
  border: 1px solid rgba(101, 213, 255, 0.26);
  box-shadow: 0 0 42px rgba(0, 221, 255, 0.12), inset 0 0 28px rgba(0, 221, 255, 0.08);
  pointer-events: none;
  z-index: 0;
}
.ring-left {
  width: 520px;
  height: 520px;
  left: -170px;
  bottom: -240px;
  animation: rotateRing 22s linear infinite;
}
.ring-right {
  width: 340px;
  height: 340px;
  right: 5vw;
  top: -130px;
  border-color: rgba(255, 204, 102, 0.24);
  animation: rotateRing 18s linear reverse infinite;
}
.top{
  width: 100%;
  height: 100px;
  display: flex;
  align-items: center;
  position: relative;
  z-index: 5;
}

.top :deep(.pageTop .left) {
  position: absolute;
  right: 0;
  width: 30%;
  justify-content: flex-end;
}

.top :deep(.pageTop .left em) {
  margin-left: 0;
  margin-right: 30px;
}

.top :deep(.pageTop .title) {
  position: absolute;
  left: 50%;
  top: 0;
  width: 40%;
  transform: translateX(-50%);
}

// 返回按钮样式
.back-button {
  position: absolute;
  left: 20px;
  top: 58px;
  transform: translateY(-50%);
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 8px 16px;
  background: linear-gradient(90deg, rgba(0, 67, 157, 0.55), rgba(2, 18, 45, 0.76));
  color: #bdefff;
  border: 1px solid rgba(101, 213, 255, 0.55);
  border-radius: 4px;
  cursor: pointer;
  transition: all 0.3s ease;
  z-index: 1000;
  box-shadow: 0 0 18px rgba(0, 183, 255, 0.18), inset 0 0 16px rgba(0, 183, 255, 0.12);

  &:hover {
    color: #fff;
    border-color: rgba(255, 204, 102, 0.78);
    transform: translateY(-50%) scale(1.05);
    box-shadow: 0 0 24px rgba(255, 204, 102, 0.22), inset 0 0 18px rgba(101, 213, 255, 0.16);
  }

  .icon-back {
    font-size: 14px;
  }
}

.data{
  width: 100%;
  height: 100%;
  min-height: 0;

  padding: 0 12px 14px;
  box-sizing: border-box;
  position: relative;
  z-index: 3;
}
.home {
  width: 100%;
  height: 100%;
  min-height: 0;
  display: flex;
  justify-content: center;
  align-items: center;
  background-size: 100% 100%;
  position: relative;
  z-index: 2;
}
.home::before {
  content: '';
  position: absolute;
  inset: 0;
  pointer-events: none;
  background: url("../assets/image/back_img.png") center bottom / 100% 100% no-repeat;
  opacity: 0.24;
  mix-blend-mode: screen;
}
.detail-halo {
  position: absolute;
  width: 82vw;
  height: 52vh;
  left: 50%;
  top: 50%;
  transform: translate(-50%, -50%);
  pointer-events: none;
  background:
      radial-gradient(ellipse at center, rgba(0, 194, 255, 0.22), rgba(0, 64, 120, 0.07) 44%, transparent 70%);
  filter: blur(4px);
}
.detail-platform {
  position: absolute;
  width: 70vw;
  height: 36vh;
  left: 50%;
  bottom: 6vh;
  transform: translateX(-50%) perspective(900px) rotateX(62deg);
  border-radius: 50%;
  border: 1px solid rgba(101, 213, 255, 0.28);
  box-shadow: 0 0 42px rgba(0, 221, 255, 0.13), inset 0 0 32px rgba(0, 221, 255, 0.08);
  pointer-events: none;
}
.detail-platform::before,
.detail-platform::after {
  content: '';
  position: absolute;
  inset: 12%;
  border: 1px dashed rgba(255, 204, 102, 0.22);
  border-radius: 50%;
}
.detail-platform::after {
  inset: 25%;
  border-color: rgba(101, 213, 255, 0.2);
  animation: rotateRing 16s linear infinite;
}

.machine{
  width: 100%;
  display: flex;
  justify-content: center;
  position: relative;
  z-index: 2;
}
.machine-frame {
  position: absolute;
  width: 72vw;
  height: 56vh;
  left: 50%;
  top: 50%;
  transform: translate(-50%, -50%);
  pointer-events: none;
  border: 1px solid rgba(101, 213, 255, 0.22);
  box-shadow: inset 0 0 45px rgba(0, 194, 255, 0.06);
  mask-image: linear-gradient(to bottom, transparent 0%, #000 18%, #000 82%, transparent 100%);
}
.machine-illustration {
  position: relative;
  width: 70vw;
}

.machine_img {
  display: block;
  width: 100%;
  height: auto;
  filter: drop-shadow(0 24px 34px rgba(0, 0, 0, 0.45)) drop-shadow(0 0 28px rgba(101, 213, 255, 0.18));
  animation: machineBreathe 4.8s ease-in-out infinite;
}

.inspection-marker {
  position: absolute;
  display: grid;
  place-items: center;
  width: 58px;
  aspect-ratio: 1;
  padding: 0;
  transform: translate(-50%, -50%);
  border: 0;
  border-radius: 50%;
  background: transparent;
  cursor: pointer;
  z-index: 2;

  &:disabled {
    cursor: default;
    filter: saturate(0.45);
    opacity: 0.78;
  }

  &:not(:disabled):hover,
  &:focus-visible,
  &.is-active {
    z-index: 3;

    .marker-dot,
    .marker-label {
      border-color: rgba(255, 204, 102, 0.9);
      box-shadow: 0 0 24px rgba(255, 204, 102, 0.34);
    }
  }

  &:focus-visible {
    outline: 2px solid #65d5ff;
    outline-offset: 2px;
  }
}

.marker-dot {
  position: absolute;
  top: 50%;
  left: 50%;
  transform: translate(-50%, -50%);
  width: 42px;
  height: 42px;
  border-radius: 50%;
  border: 1px solid rgba(189, 239, 255, 0.92);
  background:
      radial-gradient(circle at 36% 30%, rgba(255, 255, 255, 0.9), transparent 16%),
      radial-gradient(circle, rgba(101, 213, 255, 0.95) 0%, rgba(0, 102, 255, 0.75) 48%, rgba(2, 18, 45, 0.82) 100%);
  box-shadow:
      0 0 24px rgba(101, 213, 255, 0.52),
      0 0 42px rgba(0, 102, 255, 0.3),
      inset 0 0 16px rgba(255, 255, 255, 0.24);
}

.marker-dot::before,
.marker-dot::after {
  content: '';
  position: absolute;
  border-radius: 50%;
}

.marker-dot::before {
  inset: 10px;
  background: #ffcc66;
  box-shadow: 0 0 16px rgba(255, 204, 102, 0.8);
  animation: corePulse 1.8s ease-in-out infinite;
}

.marker-dot::after {
  inset: -7px;
  border: 1px dashed rgba(101, 213, 255, 0.58);
  animation: rotateRing 5s linear infinite;
}

.marker-label {
  position: absolute;
  top: 100%;
  left: 50%;
  transform: translateX(-50%);
  min-width: 86px;
  height: 44px;
  box-sizing: border-box;
  padding: 7px 12px 6px;
  display: flex;
  flex-direction: column;
  justify-content: center;
  border: 1px solid rgba(101, 213, 255, 0.44);
  border-radius: 4px;
  color: #fff;
  background:
      linear-gradient(90deg, rgba(2, 18, 45, 0.9), rgba(0, 67, 157, 0.58)),
      radial-gradient(circle at 0% 50%, rgba(101, 213, 255, 0.2), transparent 60%);
  box-shadow: 0 0 18px rgba(0, 183, 255, 0.16), inset 0 0 16px rgba(0, 183, 255, 0.1);
  backdrop-filter: blur(6px);
}

.marker-label::before {
  content: '';
  position: absolute;
  top: -5px;
  left: 50%;
  width: 8px;
  height: 8px;
  border-left: 1px solid rgba(101, 213, 255, 0.54);
  border-top: 1px solid rgba(101, 213, 255, 0.54);
  background: rgba(2, 18, 45, 0.9);
  transform: translateX(-50%) rotate(45deg);
}

.marker-label strong {
  max-width: 96px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-size: 13px;
  line-height: 17px;
  font-family: AlibabaPuHuiTiB;
  color: #eaf9ff;
  text-shadow: 0 0 10px rgba(101, 213, 255, 0.45);
}

.marker-label span {
  margin-top: 1px;
  font-size: 10px;
  line-height: 12px;
  font-family: DIN-Bold;
  color: #ffcc66;
  letter-spacing: 2px;
}

.label-left .marker-label {
  top: 50%;
  left: auto;
  right: 100%;
  transform: translateY(-50%);
}

.label-left .marker-label::before {
  top: 50%;
  left: auto;
  right: -5px;
  transform: translateY(-50%) rotate(135deg);
}

.label-below-right .marker-label {
  left: 15%;
  transform: none;
}

.label-below-right .marker-label::before {
  left: 23%;
}

.inspection-marker:disabled .marker-dot::before,
.inspection-marker:disabled .marker-dot::after {
  animation: none;
}

@media (prefers-reduced-motion: reduce) {
  .inspection-marker .marker-dot::before,
  .inspection-marker .marker-dot::after {
    animation: none;
  }
}

@keyframes corePulse {
  0%, 100% {
    transform: scale(0.75);
    opacity: 0.9;
  }
  50% {
    transform: scale(1.12);
    opacity: 1;
  }
}

@keyframes machineBreathe {
  0%, 100% {
    filter: drop-shadow(0 24px 34px rgba(0, 0, 0, 0.45)) drop-shadow(0 0 24px rgba(101, 213, 255, 0.16));
  }
  50% {
    filter: drop-shadow(0 24px 34px rgba(0, 0, 0, 0.45)) drop-shadow(0 0 36px rgba(101, 213, 255, 0.26));
  }
}

/* 其他原有样式保持不变 */
.machine-grid {
  display: flex;
  flex-direction: column;
  justify-content: center;
  align-items: center;
  gap: -20px;
  width: 80%;
  height: 100%;
  position: relative;
}

.machine-row {
  display: flex;
  justify-content: space-around;
  align-items: center;
  width: 100%;
  flex: 1;
  position: relative;
}

.machine-item {
  display: flex;
  flex-direction: column;
  justify-content: center;
  align-items: center;
  gap: -10px;
  flex: 1;
  max-width: 200px;
  cursor: pointer;
  transition: all 0.3s ease;
  position: relative;

  &:hover {
    .machine-img {
      transform: scale(1.02);
    }
    .machine-name {
      background: rgba(0, 0, 0, 0.6);
    }
  }

  &.highlight {
    .machine-img {
      animation: moderateHighlight 1.2s ease-in-out;
      filter: brightness(1.15) drop-shadow(0 0 15px rgba(142, 159, 250, 0.6));
    }
  }
}

.machine-img {
  width: 620px;
  height: 150px;
  object-fit: contain;
  transition: all 0.3s ease;
}

.machine-name {
  color: #fff;
  font-size: 16px;
  text-align: center;
  background: rgba(0, 0, 0, 0.5);
  padding: 5px 10px;
  border-radius: 4px;
  transition: all 0.3s ease;
}

@keyframes moderateHighlight {
  0%, 100% {
    filter: brightness(1.1) drop-shadow(0 0 8px rgba(142, 159, 250, 0.4));
    transform: scale(1);
  }
  50% {
    filter: brightness(1.2) drop-shadow(0 0 20px rgba(142, 159, 250, 0.8));
    transform: scale(1.02);
  }
}

.item1 {
  height: 100%;
  min-height: 0;
}

.item2s {
  height: 100%;
  min-height: 0;
}

@keyframes rotateRing {
  to {
    transform: rotate(360deg);
  }
}
</style>
