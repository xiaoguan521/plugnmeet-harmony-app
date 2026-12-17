import { url as urlKit } from '@kit.ArkTS';

export interface ParsedMeetingLink {
  kind: 'direct' | 'share';
  directUrl: string;
  baseOrigin: string;
  roomId: string;
  shareCode: string;
}

export class MeetingLinkParser {
  static parse(rawText: string): ParsedMeetingLink | null {
    const trimmed = rawText.trim();
    if (trimmed.length === 0) {
      return null;
    }
    const urlMatch = trimmed.match(/https?:\/\/[^\s\u4e00-\u9fa5，。；、》）】"']+/);
    const candidate = urlMatch && urlMatch.length > 0 ? urlMatch[0] : trimmed;

    try {
      const parsed = urlKit.URL.parseURL(candidate);
      const protocol = parsed.protocol.toLowerCase();
      if (protocol !== 'http:' && protocol !== 'https:') {
        return null;
      }
      const hostname = parsed.hostname.toLowerCase();
      if (hostname.length === 0) {
        return null;
      }
      const port = parsed.port;
      const isDefault = (protocol === 'http:' && port === '80') || (protocol === 'https:' && port === '443');
      const origin = port.length > 0 && !isDefault ? `${protocol}//${hostname}:${port}` : `${protocol}//${hostname}`;

      const token = parsed.params.get('access_token');
      if (token && token.trim().length > 0) {
        return {
          kind: 'direct',
          directUrl: candidate,
          baseOrigin: origin,
          roomId: '',
          shareCode: ''
        };
      }

      const roomId = (parsed.params.get('room_id') ?? '').trim();
      const code = (parsed.params.get('code') ?? '').trim();
      if (roomId.length > 0 && code.length > 0) {
        return {
          kind: 'share',
          directUrl: '',
          baseOrigin: origin,
          roomId: roomId,
          shareCode: code
        };
      }
      return null;
    } catch {
      return null;
    }
  }
}
