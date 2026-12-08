import request from '../request.js'
import { normalizeCollector, normalizeLineInfo } from '../lineInfoData.js';

// 不传日期、班次时由后端解析当前北京时间班次（包含跨午夜班次）。
export function getShiftDefectStatistics(params, signal) {
    return request({
        url: '/api/ShiftDefectStatistics/by-line',
        method: 'get',
        params,
        signal,
        timeout: 15000
    })
}

const lineInfoUrl = '/LineInfo/LineInfo';
const isLineGroup = group => typeof group?.line === 'string' && Array.isArray(group.points);

async function requestLineInfo(config) {
    let body;
    try {
        body = await request({ url: lineInfoUrl, timeout: 15000, ...config });
    } catch (error) {
        const response = error.response;
        if (response) error.message = response.data?.message || response.data?.title || error.message;
        throw error;
    }
    if ((body?.status ?? body?.code) !== 200) {
        throw new Error(body?.message || body?.title || '获取产线信息失败');
    }
    return body;
}

// 全部产线，POST 无请求体。
export async function getlineInfo() {
    const body = await requestLineInfo({ method: 'post' });
    if (!Array.isArray(body.data) || !body.data.every(isLineGroup)) {
        throw new Error('产线列表响应格式错误');
    }
    return { ...body, data: normalizeLineInfo(body.data) };
}

// 单个采集库，查询参数使用全量接口返回的原始值。
export async function getLineCollector(line, pcName, signal) {
    const body = await requestLineInfo({ method: 'get', params: { line, pcname: pcName }, signal });
    if (!isLineGroup(body.data) || typeof body.data.pcName !== 'string') {
        throw new Error('采集库响应格式错误');
    }
    return normalizeCollector(body.data);
}

// NG图片列表
export function getNgImageList(params) {
    return request({
        url: '/api/NgImageInfo/list',
        method: 'get',
        params
    })
}
