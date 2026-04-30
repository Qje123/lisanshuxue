import http from '@ohos.net.http';
import { RequestUtil } from './RequestUtil';

export class HttpUtil {
  static request(path: string, method: http.RequestMethod, extraData?: Record<string, string | number | boolean | null | Object>): Promise<Object | string> {
    if (method === http.RequestMethod.GET) {
      return RequestUtil.get<Object | string>(path);
    }
    if (method === http.RequestMethod.POST) {
      return RequestUtil.post<Object | string>(path, extraData);
    }
    if (method === http.RequestMethod.PUT) {
      return RequestUtil.put<Object | string>(path, extraData);
    }
    if (method === http.RequestMethod.DELETE) {
      return RequestUtil.delete<Object | string>(path, extraData);
    }
    return RequestUtil.request<Object | string>(path, method, extraData);
  }

  static get(path: string): Promise<Object | string> {
    return HttpUtil.request(path, http.RequestMethod.GET);
  }

  static post(path: string, data?: Object): Promise<Object | string> {
    return HttpUtil.request(path, http.RequestMethod.POST, data);
  }
}
