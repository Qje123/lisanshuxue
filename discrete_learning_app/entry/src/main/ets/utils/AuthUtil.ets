import preferences from '@ohos.data.preferences';
import { UserInfo } from '../models/Types';
import { StorageUtil } from './StorageUtil';

export class AuthUtil {
  static async getPreferences(): Promise<preferences.Preferences> {
    return await StorageUtil.getPreferences();
  }

  static async saveToken(token: string): Promise<void> {
    await StorageUtil.saveToken(token);
  }

  static async getToken(): Promise<string> {
    return await StorageUtil.getToken();
  }

  static async saveUserInfo(userInfo: string | UserInfo): Promise<void> {
    if (typeof userInfo === 'string') {
      await StorageUtil.saveUserInfo(JSON.parse(userInfo) as UserInfo);
      return;
    }
    await StorageUtil.saveUserInfo(userInfo);
  }

  static async getUserInfo(): Promise<UserInfo | null> {
    return await StorageUtil.getUserInfo();
  }

  static async clearAuth(): Promise<void> {
    await StorageUtil.clearAuth();
  }
}
