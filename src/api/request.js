import axios from 'axios'
import { getToken, clearAuth } from './authSession';

const service = axios.create({
    // 开发与部署均使用同源路径，由前端服务器代理到对应后端。
    baseURL: '',
    timeout: 100000,
})

let hasNetworkError = false

function notifyApiStatus(type, error) {
    if (typeof window === 'undefined') return

    window.dispatchEvent(new CustomEvent('api-status-change', {
        detail: {
            type,
            status: error?.response?.status,
            message: error?.response?.data?.message || error?.message || '',
            url: error?.config?.url || ''
        }
    }))
}

// request interceptor
service.interceptors.request.use(config => {
    const token = getToken()
    if (token) {
        config.headers['Authorization'] = config.headers['Authorization'] || 'Basic c2FiZXI6c2FiZXJfc2VjcmV0' // 让每个请求携带token-- ['X-Token']为自定义key 请根据实际情况自行修改
        config.headers['Blade-Auth'] = token // 让每个请求携带token-- ['X-Token']为自定义key 请根据实际情况自行修改
    }
    return config
}, error => {
    return Promise.reject(error)
})

// respone interceptor
service.interceptors.response.use(
    // response => response,
    response => {
        if (hasNetworkError) {
            hasNetworkError = false
            notifyApiStatus('recovered')
        }
        const res = response.data
        return res;
    },
    error => {
        if (axios.isCancel(error)) return Promise.reject(error)
        if ((error?.response?.status === 401 || error?.response?.data?.code == 401) && getToken()) {
            clearAuth();
            window.location.hash = '/login';
        }
        const isUnavailable = !error?.response || error.code === 'ECONNABORTED' || error.response?.status >= 500
        if (isUnavailable) {
            hasNetworkError = true
            notifyApiStatus('error', error)
        }
        return Promise.reject(error)
    })

// 用户登录
export function userLogin(data) {
    return axios.post(`/login`, data)
  }
  

export default service
