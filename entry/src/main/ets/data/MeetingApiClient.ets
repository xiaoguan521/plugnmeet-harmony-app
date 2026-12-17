import { http } from '@kit.NetworkKit';

export const FIXED_SERVER_URL: string = 'https://meet.jbysoft.com';
export const FIXED_PASSCODE: string = 'Sy123456';

export interface JoinMeetingResult {
  roomId: string;
  roomTitle: string;
  joinUrl: string;
  shareCode: string;
  shareUrl: string;
}

interface MobileCreatePayload {
  passcode: string;
  user_id: string;
  name: string;
  room_title?: string;
  client_type: string;
  enable_cloud_recording: boolean;
}

interface PublicJoinPayload {
  room_id: string;
  code: string;
  name: string;
  client_type: string;
}

interface ApiDataPayload {
  room_id?: string;
  room_title?: string;
  join_url?: string;
  join_path?: string;
  share_code?: string;
  share_url?: string;
}

interface ApiResponseEnvelope {
  status?: boolean;
  msg?: string;
  data?: ApiDataPayload;
}

export class MeetingApiClient {
  private static normalizeBaseUrl(rawUrl: string): string {
    const trimmed = rawUrl.trim().replace(/\/+$/, '');
    if (trimmed.length === 0) {
      return FIXED_SERVER_URL;
    }
    return trimmed;
  }

  private static resolveFullUrl(base: string, maybeRelative: string): string {
    if (maybeRelative.length === 0) {
      return '';
    }
    if (maybeRelative.startsWith('http://') || maybeRelative.startsWith('https://')) {
      return maybeRelative;
    }
    return `${base}${maybeRelative.startsWith('/') ? '' : '/'}${maybeRelative}`;
  }

  static async mobileCreate(
    userId: string,
    displayName: string,
    roomTitle: string,
    enableCloudRecording: boolean
  ): Promise<JoinMeetingResult> {
    const base = MeetingApiClient.normalizeBaseUrl(FIXED_SERVER_URL);
    const payload: MobileCreatePayload = {
      passcode: FIXED_PASSCODE,
      user_id: userId.trim(),
      name: displayName.trim(),
      client_type: 'WEB',
      enable_cloud_recording: enableCloudRecording
    };
    if (roomTitle.trim().length > 0) {
      payload.room_title = roomTitle.trim();
    }

    const req = http.createHttp();
    const headers: Record<string, string> = {
      'Content-Type': 'application/json; charset=utf-8'
    };
    try {
      const resp = await req.request(`${base}/ext/client/meeting/mobile-create`, {
        method: http.RequestMethod.POST,
        header: headers,
        extraData: JSON.stringify(payload),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 12000,
        readTimeout: 15000
      });
      const bodyStr = typeof resp.result === 'string' ? resp.result : JSON.stringify(resp.result);
      const parsed = JSON.parse(bodyStr) as ApiResponseEnvelope;
      if (resp.responseCode < 200 || resp.responseCode >= 300 || parsed.status !== true || !parsed.data) {
        throw new Error(parsed.msg ?? `发起会议失败 (HTTP ${resp.responseCode})`);
      }
      const data = parsed.data;
      const joinUrl = MeetingApiClient.resolveFullUrl(base, data.join_url ?? data.join_path ?? '');
      if (joinUrl.length === 0) {
        throw new Error('服务端未返回有效的入会地址');
      }
      const resolvedRoomId = data.room_id ?? '';
      const resolvedShareCode = data.share_code ?? '';
      return {
        roomId: resolvedRoomId,
        roomTitle: data.room_title ?? (roomTitle.trim().length > 0 ? roomTitle.trim() : `${displayName}的快速会议`),
        joinUrl: joinUrl,
        shareCode: resolvedShareCode,
        shareUrl: MeetingApiClient.resolveFullUrl(base, data.share_url ?? '')
      };
    } finally {
      req.destroy();
    }
  }

  static async publicJoin(
    serverUrl: string,
    roomId: string,
    shareCode: string,
    displayName: string
  ): Promise<JoinMeetingResult> {
    const base = MeetingApiClient.normalizeBaseUrl(serverUrl);
    const cleanRoomId = roomId.replace(/\s+/g, '').trim();
    const cleanCode = shareCode.trim();
    const payload: PublicJoinPayload = {
      room_id: cleanRoomId,
      code: cleanCode,
      name: displayName.trim(),
      client_type: 'WEB'
    };

    const req = http.createHttp();
    const headers: Record<string, string> = {
      'Content-Type': 'application/json; charset=utf-8'
    };
    try {
      const resp = await req.request(`${base}/ext/client/meeting/public-join`, {
        method: http.RequestMethod.POST,
        header: headers,
        extraData: JSON.stringify(payload),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 12000,
        readTimeout: 15000
      });
      const bodyStr = typeof resp.result === 'string' ? resp.result : JSON.stringify(resp.result);
      const parsed = JSON.parse(bodyStr) as ApiResponseEnvelope;
      if (resp.responseCode < 200 || resp.responseCode >= 300 || parsed.status !== true || !parsed.data) {
        throw new Error(parsed.msg ?? `加入会议失败 (HTTP ${resp.responseCode})`);
      }
      const data = parsed.data;
      const joinUrl = MeetingApiClient.resolveFullUrl(base, data.join_url ?? data.join_path ?? '');
      if (joinUrl.length === 0) {
        throw new Error('服务端未返回有效的入会地址');
      }
      const resolvedRoomId = data.room_id ?? cleanRoomId;
      return {
        roomId: resolvedRoomId,
        roomTitle: data.room_title ?? '视频会议',
        joinUrl: joinUrl,
        shareCode: cleanCode,
        shareUrl: `${base}/assets/join.html?room_id=${resolvedRoomId}&code=${cleanCode}`
      };
    } finally {
      req.destroy();
    }
  }
}
