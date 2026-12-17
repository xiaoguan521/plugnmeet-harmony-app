import { promptAction, router } from '@kit.ArkUI';
import {
  PlugNmeetController,
  PlugNmeetMeetingView
} from 'plugnmeet-harmony-sdk';

export interface MeetingPageParams {
  joinUrl: string;
  title?: string;
}

@Entry
@Component
struct MeetingPage {
  private meetingController: PlugNmeetController = new PlugNmeetController();
  @State private joinUrl: string = '';
  @State private title: string = '神玥会议';

  aboutToAppear(): void {
    const params = router.getParams() as MeetingPageParams | undefined;
    this.joinUrl = params?.joinUrl ?? '';
    this.title = params?.title ?? '神玥会议';
  }

  onBackPress(): boolean {
    return this.meetingController.requestGracefulClose();
  }

  build() {
    Column() {
      PlugNmeetMeetingView({
        joinUrl: this.joinUrl,
        controller: this.meetingController,
        options: {
          title: this.title,
          keepScreenOn: true,
          enableBackgroundKeepAlive: true,
          enableLeaveConfirm: true,
          openExternalLinks: true,
          respectSafeArea: true,
          debugWebView: false
        },
        callbacks: {
          onMeetingOpened: (url: string): void => {
            console.info(`[MeetingPage] opened: ${url}`);
          },
          onMeetingClosed: (reason: string): void => {
            console.info(`[MeetingPage] closed: ${reason}`);
            router.back();
          },
          onMeetingError: (message: string, context?: string): void => {
            console.error(`[MeetingPage] error (${context ?? ''}): ${message}`);
            promptAction.showToast({ message: message, duration: 2500 });
          }
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#14161A')
  }
}
