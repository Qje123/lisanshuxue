export class AppConstants {
  // 后端 API 基础地址
  // 局域网 IP 地址，确保真机/模拟器能访问到本地后端服务
  static readonly BASE_URL: string = 'http://192.168.124.2:8080';
  
  static readonly TOKEN_KEY: string = 'auth_token';
  static readonly USER_INFO_KEY: string = 'user_info';
}
