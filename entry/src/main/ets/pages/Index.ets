import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { promptAction, router } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { FIXED_SERVER_URL, MeetingApiClient } from '../data/MeetingApiClient';
import { MeetingLinkParser } from '../data/MeetingLinkParser';
import { MeetingPageParams } from './MeetingPage';

PersistentStorage.persistProp<string>('pnm_display_name', '');
PersistentStorage.persistProp<string>('pnm_device_user_id', '');

@Entry
@Component
struct Index {
  @StorageLink('pnm_display_name') displayName: string = '';
  @StorageLink('pnm_device_user_id') deviceUserId: string = '';

  @State private roomIdInput: string = '';
  @State private shareCodeInput: string = '';
  @State private directLinkInput: string = '';
  @State private roomTitleInput: string = '';
  @State private isLoading: boolean = false;
  @State private statusTip: string = '';
  @State private permissionsReady: boolean = false;

  aboutToAppear(): void {
    if (this.deviceUserId.trim().length === 0) {
      const rand = Math.floor(100000 + Math.random() * 900000).toString();
      this.deviceUserId = `hm_${Date.now().toString(36)}_${rand}`;
    }
  }

  private async ensurePermissions(): Promise<boolean> {
    const ctx = getContext(this) as common.UIAbilityContext;
    const perms: Permissions[] = ['ohos.permission.CAMERA', 'ohos.permission.MICROPHONE'];
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const result = await atManager.requestPermissionsFromUser(ctx, perms);
      let allGranted = true;
      for (let i = 0; i < result.authResults.length; i++) {
        if (result.authResults[i] !== 0) {
          allGranted = false;
        }
      }
      this.permissionsReady = allGranted;
      if (!allGranted) {
        promptAction.showToast({ message: '请授予摄像头与麦克风权限以正常参会', duration: 2500 });
      }
      return allGranted;
    } catch {
      promptAction.showToast({ message: '权限申请异常，请在系统设置中开启摄像头与麦克风', duration: 2500 });
      return false;
    }
  }

  private validateName(): string | null {
    const trimmed = this.displayName.trim();
    if (trimmed.length === 0) {
      promptAction.showToast({ message: '请先输入您的入会姓名', duration: 2000 });
      return null;
    }
    return trimmed;
  }

  private openMeetingPage(joinUrl: string, title: string): void {
    const params: MeetingPageParams = {
      joinUrl: joinUrl,
      title: title
    };
    router.pushUrl({
      url: 'pages/MeetingPage',
      params: params
    }).catch((err: BusinessError) => {
      promptAction.showToast({ message: `打开会议页失败: ${err.message}`, duration: 2500 });
    });
  }

  private async handleQuickCreate(): Promise<void> {
    if (this.isLoading) {
      return;
    }
    const name = this.validateName();
    if (name === null) {
      return;
    }
    const ok = await this.ensurePermissions();
    if (!ok) {
      return;
    }
    this.isLoading = true;
    this.statusTip = '正在创建会议...';
    try {
      const res = await MeetingApiClient.mobileCreate(
        this.deviceUserId,
        name,
        this.roomTitleInput.trim(),
        false
      );
      this.statusTip = `会议号：${res.roomId}${res.shareCode.length > 0 ? `  口令：${res.shareCode}` : ''}`;
      this.openMeetingPage(res.joinUrl, res.roomTitle);
    } catch (e) {
      const msg = e instanceof Error ? e.message : '发起会议失败';
      this.statusTip = msg;
      promptAction.showToast({ message: msg, duration: 2500 });
    } finally {
      this.isLoading = false;
    }
  }

  private async handleJoinByRoomId(): Promise<void> {
    if (this.isLoading) {
      return;
    }
    const name = this.validateName();
    if (name === null) {
      return;
    }
    if (this.roomIdInput.trim().length === 0 || this.shareCodeInput.trim().length === 0) {
      promptAction.showToast({ message: '请输入会议号与入会口令', duration: 2000 });
      return;
    }
    const ok = await this.ensurePermissions();
    if (!ok) {
      return;
    }
    this.isLoading = true;
    this.statusTip = '正在加入会议...';
    try {
      const res = await MeetingApiClient.publicJoin(
        FIXED_SERVER_URL,
        this.roomIdInput,
        this.shareCodeInput,
        name
      );
      this.statusTip = '';
      this.openMeetingPage(res.joinUrl, res.roomTitle);
    } catch (e) {
      const msg = e instanceof Error ? e.message : '加入会议失败';
      this.statusTip = msg;
      promptAction.showToast({ message: msg, duration: 2500 });
    } finally {
      this.isLoading = false;
    }
  }

  private async handleDirectLinkJoin(): Promise<void> {
    if (this.isLoading) {
      return;
    }
    const parsed = MeetingLinkParser.parse(this.directLinkInput);
    if (parsed === null) {
      promptAction.showToast({ message: '未识别到有效会议链接（需包含 access_token 或 room_id & code）', duration: 2500 });
      return;
    }
    const ok = await this.ensurePermissions();
    if (!ok) {
      return;
    }
    if (parsed.kind === 'direct') {
      this.openMeetingPage(parsed.directUrl, '神玥会议');
      return;
    }
    const name = this.validateName();
    if (name === null) {
      return;
    }
    this.isLoading = true;
    this.statusTip = '正在解析链接并加入会议...';
    try {
      const res = await MeetingApiClient.publicJoin(
        parsed.baseOrigin,
        parsed.roomId,
        parsed.shareCode,
        name
      );
      this.statusTip = '';
      this.openMeetingPage(res.joinUrl, res.roomTitle);
    } catch (e) {
      const msg = e instanceof Error ? e.message : '链接入会失败';
      this.statusTip = msg;
      promptAction.showToast({ message: msg, duration: 2500 });
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Scroll() {
      Column({ space: 16 }) {
        // 顶部品牌标题
        Column({ space: 6 }) {
          Text('神玥会议')
            .fontSize(26)
            .fontWeight(FontWeight.Bold)
            .fontColor('#111827')
          Text('HarmonyOS NEXT 验证版')
            .fontSize(13)
            .fontColor('#6B7280')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ top: 12 })

        // 卡片 1：个人信息与权限预授权
        Column({ space: 12 }) {
          Text('个人信息')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor('#1F2937')
            .width('100%')

          TextInput({ placeholder: '请输入入会姓名（必填）', text: this.displayName })
            .height(44)
            .backgroundColor('#F3F4F6')
            .borderRadius(10)
            .onChange((val: string) => {
              this.displayName = val;
            })

          Row() {
            Text(this.permissionsReady ? '摄像头与麦克风已授权' : '建议先完成音视频权限授权')
              .fontSize(13)
              .fontColor(this.permissionsReady ? '#059669' : '#6B7280')
              .layoutWeight(1)
            Button(this.permissionsReady ? '已授权' : '权限授权')
              .fontSize(13)
              .height(34)
              .backgroundColor(this.permissionsReady ? '#D1FAE5' : '#EFF6FF')
              .fontColor(this.permissionsReady ? '#047857' : '#2563EB')
              .onClick(() => {
                void this.ensurePermissions();
              })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#FFFFFF')
        .borderRadius(14)

        // 卡片 2：快速开会
        Column({ space: 12 }) {
          Text('快速开会')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor('#1F2937')
            .width('100%')

          TextInput({ placeholder: '会议主题（可选，默认“姓名+的快速会议”）', text: this.roomTitleInput })
            .height(44)
            .backgroundColor('#F3F4F6')
            .borderRadius(10)
            .onChange((val: string) => {
              this.roomTitleInput = val;
            })

          Button(this.isLoading ? '处理中...' : '立即发起会议')
            .width('100%')
            .height(46)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .backgroundColor('#2563EB')
            .fontColor('#FFFFFF')
            .borderRadius(10)
            .enabled(!this.isLoading)
            .onClick(() => {
              void this.handleQuickCreate();
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#FFFFFF')
        .borderRadius(14)

        // 卡片 3：输入会议号加入
        Column({ space: 12 }) {
          Text('加入会议')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor('#1F2937')
            .width('100%')

          TextInput({ placeholder: '请输入会议号', text: this.roomIdInput })
            .height(44)
            .backgroundColor('#F3F4F6')
            .borderRadius(10)
            .onChange((val: string) => {
              this.roomIdInput = val;
            })

          TextInput({ placeholder: '请输入入会口令', text: this.shareCodeInput })
            .height(44)
            .backgroundColor('#F3F4F6')
            .borderRadius(10)
            .onChange((val: string) => {
              this.shareCodeInput = val;
            })

          Button('加入会议')
            .width('100%')
            .height(44)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .backgroundColor('#10B981')
            .fontColor('#FFFFFF')
            .borderRadius(10)
            .enabled(!this.isLoading)
            .onClick(() => {
              void this.handleJoinByRoomId();
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#FFFFFF')
        .borderRadius(14)

        // 卡片 4：链接直入
        Column({ space: 12 }) {
          Text('链接直入')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor('#1F2937')
            .width('100%')

          TextInput({ placeholder: '粘贴入会链接或邀请文案（含 access_token 或 room_id/code）', text: this.directLinkInput })
            .height(44)
            .backgroundColor('#F3F4F6')
            .borderRadius(10)
            .onChange((val: string) => {
              this.directLinkInput = val;
            })

          Button('通过链接加入')
            .width('100%')
            .height(44)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .backgroundColor('#374151')
            .fontColor('#FFFFFF')
            .borderRadius(10)
            .enabled(!this.isLoading)
            .onClick(() => {
              void this.handleDirectLinkJoin();
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor('#FFFFFF')
        .borderRadius(14)

        if (this.statusTip.length > 0) {
          Text(this.statusTip)
            .fontSize(13)
            .fontColor('#4B5563')
            .width('100%')
            .padding({ left: 4, right: 4 })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 28 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F3F4F6')
  }
}
