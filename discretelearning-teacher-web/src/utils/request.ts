import axios from 'axios'
import { ElMessage } from 'element-plus'
import router from '../router'
import { clearAuthStorage, getToken } from './token'

const request = axios.create({
  baseURL: 'http://127.0.0.1:8080',
  timeout: 10000,
})

request.interceptors.request.use((config) => {
  const token = getToken()
  if (token) {
    config.headers.Authorization = `Bearer ${token}`
  }
  return config
})

request.interceptors.response.use(
  (response) => response.data,
  (error) => {
    const statusCode = error?.response?.status
    const message = error?.response?.data?.message ?? error?.message ?? '请求失败'

    if (statusCode === 401) {
      clearAuthStorage()
      router.replace('/login')
      ElMessage.error('登录已失效，请重新登录')
      return Promise.reject(error)
    }

    ElMessage.error(message)
    return Promise.reject(error)
  },
)

export default request
