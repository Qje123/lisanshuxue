import http from '@ohos.net.http';
import promptAction from '@ohos.promptAction';
import { request } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { ApiConfig } from '../common/ApiConfig';
import { StorageUtil } from './StorageUtil';

interface ResultLike {
  code?: number;
  message?: string;
}

export class RequestUtil {
  private static buildUrl(path: string): string {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    return `${ApiConfig.BASE_URL}${path}`;
  }

  private static getResultMessage(data: Object | string | undefined): string {
    if (typeof data === 'string') {
      return data;
    }
    const resultLike = data as ResultLike | undefined;
    if (resultLike && typeof resultLike.message === 'string' && resultLike.message.length > 0) {
      return resultLike.message;
    }
    return '请求失败，请稍后重试';
  }

  static async request<T>(path: string, method: http.RequestMethod, payload?: Object): Promise<T> {
    const httpRequest = http.createHttp();
    const token = await StorageUtil.getToken();
    const url = RequestUtil.buildUrl(path);

    const options: http.HttpRequestOptions = {
      method: method,
      header: {
        'Content-Type': 'application/json',
        'Authorization': token ? `Bearer ${token}` : ''
      },
      expectDataType: http.HttpDataType.OBJECT
    };

    if (payload && method !== http.RequestMethod.GET) {
      options.extraData = JSON.stringify(payload);
    }

    try {
      const response = await httpRequest.request(url, options);
      const result = response.result as Object | string | undefined;
      if (response.responseCode >= 200 && response.responseCode < 300) {
        return result as T;
      }

      const errorMessage = RequestUtil.getResultMessage(result);
      promptAction.showToast({ message: errorMessage });
      throw new Error(errorMessage);
    } catch (err) {
      const fallbackMessage = '网络异常，请检查服务地址或后端状态';
      promptAction.showToast({ message: fallbackMessage });
      console.error('RequestUtil Error:', JSON.stringify(err));
      throw new Error(fallbackMessage);
    } finally {
      httpRequest.destroy();
    }
  }

  static get<T>(path: string): Promise<T> {
    return RequestUtil.request<T>(path, http.RequestMethod.GET);
  }

  static post<T>(path: string, payload?: Object): Promise<T> {
    return RequestUtil.request<T>(path, http.RequestMethod.POST, payload);
  }

  static put<T>(path: string, payload?: Object): Promise<T> {
    return RequestUtil.request<T>(path, http.RequestMethod.PUT, payload);
  }

  static delete<T>(path: string, payload?: Object): Promise<T> {
    return RequestUtil.request<T>(path, http.RequestMethod.DELETE, payload);
  }

  static async uploadCacheFile<T>(path: string, fileName: string, cacheFileName: string, fileType: string): Promise<T> {
    const token = await StorageUtil.getToken();
    const url = RequestUtil.buildUrl(path);
    const context = getContext() as common.UIAbilityContext;

    const uploadConfig: request.UploadConfig = {
      url: url,
      header: {
        'Content-Type': 'multipart/form-data',
        'Authorization': token ? `Bearer ${token}` : ''
      },
      method: 'POST',
      files: [
        {
          filename: fileName,
          name: 'file',
          uri: `internal://cache/${cacheFileName}`,
          type: fileType
        }
      ],
      data: []
    };

    return new Promise((resolve: (value: T) => void, reject: (reason?: Error) => void) => {
      let responseBody: string = '';
      try {
        request.uploadFile(context, uploadConfig).then((uploadTask: request.UploadTask) => {
          uploadTask.on('headerReceive', (header: Object) => {
            const headerData = header as Record<string, Object | string>;
            const body = headerData['body'];
            if (typeof body === 'string') {
              responseBody = body;
            }
          });
          uploadTask.on('complete', () => {
            try {
              if (!responseBody || responseBody.length === 0) {
                reject(new Error('上传图片失败，请稍后重试'));
                return;
              }
              resolve(JSON.parse(responseBody) as T);
            } catch (_err) {
              reject(new Error('上传结果解析失败'));
            }
          });
          uploadTask.on('fail', () => {
            reject(new Error('上传图片失败，请稍后重试'));
          });
        }).catch((err: Error) => {
          reject(err);
        });
      } catch (err) {
        reject(err as Error);
      }
    });
  }
}
