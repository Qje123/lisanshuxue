import preferences from '@ohos.data.preferences';
import { ApiConfig } from '../common/ApiConfig';
import { UserInfo } from '../models/Types';

export class StorageUtil {
  private static pref: preferences.Preferences | null = null;

  static async getPreferences(): Promise<preferences.Preferences> {
    if (!StorageUtil.pref) {
      let context = getContext();
      StorageUtil.pref = await preferences.getPreferences(context, ApiConfig.PREF_NAME);
    }
    return StorageUtil.pref;
  }

  static async setString(key: string, value: string): Promise<void> {
    const pref = await StorageUtil.getPreferences();
    await pref.put(key, value);
    await pref.flush();
  }

  static async getString(key: string, defaultValue: string = ''): Promise<string> {
    const pref = await StorageUtil.getPreferences();
    return await pref.get(key, defaultValue) as string;
  }

  static async remove(key: string): Promise<void> {
    const pref = await StorageUtil.getPreferences();
    await pref.delete(key);
    await pref.flush();
  }

  static async saveToken(token: string): Promise<void> {
    await StorageUtil.setString(ApiConfig.TOKEN_KEY, token);
  }

  static async getToken(): Promise<string> {
    return await StorageUtil.getString(ApiConfig.TOKEN_KEY, '');
  }

  static async saveUserId(userId: string): Promise<void> {
    await StorageUtil.setString(ApiConfig.USER_ID_KEY, userId);
  }

  static async getUserId(): Promise<string> {
    const userIdStr = await StorageUtil.getString(ApiConfig.USER_ID_KEY, '');
    return userIdStr;
  }

  static async saveUsername(username: string): Promise<void> {
    await StorageUtil.setString(ApiConfig.USERNAME_KEY, username);
  }

  static async getUsername(): Promise<string> {
    return await StorageUtil.getString(ApiConfig.USERNAME_KEY, '');
  }

  static async saveRealName(realName: string): Promise<void> {
    await StorageUtil.setString(ApiConfig.REAL_NAME_KEY, realName);
  }

  static async getRealName(): Promise<string> {
    return await StorageUtil.getString(ApiConfig.REAL_NAME_KEY, '');
  }

  static async saveRole(role: string): Promise<void> {
    await StorageUtil.setString(ApiConfig.ROLE_KEY, role);
  }

  static async getRole(): Promise<string> {
    return await StorageUtil.getString(ApiConfig.ROLE_KEY, '');
  }

  static async saveUserInfo(userInfo: UserInfo): Promise<void> {
    await StorageUtil.setString(ApiConfig.USER_INFO_KEY, JSON.stringify(userInfo));
  }

  static async getUserInfo(): Promise<UserInfo | null> {
    const infoStr = await StorageUtil.getString(ApiConfig.USER_INFO_KEY, '');
    if (!infoStr) {
      return null;
    }
    return JSON.parse(infoStr) as UserInfo;
  }

  static async clearAuth(): Promise<void> {
    await StorageUtil.remove(ApiConfig.TOKEN_KEY);
    await StorageUtil.remove(ApiConfig.USER_ID_KEY);
    await StorageUtil.remove(ApiConfig.USERNAME_KEY);
    await StorageUtil.remove(ApiConfig.REAL_NAME_KEY);
    await StorageUtil.remove(ApiConfig.ROLE_KEY);
    await StorageUtil.remove(ApiConfig.USER_INFO_KEY);
  }
}
