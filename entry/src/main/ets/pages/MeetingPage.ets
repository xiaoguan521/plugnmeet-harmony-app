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
  @State private diagLines: string[] = [];

  private appendDiag(line: string): void {
    const next = [...this.diagLines, line];
    if (next.length > 6) {
      this.diagLines = next.slice(next.length - 6);
    } else {
      this.diagLines = next;
    }
  }

  aboutToAppear(): void {
    const params = router.getParams() as MeetingPageParams | undefined;
    this.joinUrl = params?.joinUrl ?? '';
    this.title = params?.title ?? '神玥会议';
  }

  onBackPress(): boolean {
    return this.meetingController.requestGracefulClose();
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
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
          debugWebView: true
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
            this.appendDiag(`[ERR ${context ?? ''}] ${message}`);
            promptAction.showToast({ message: message, duration: 2500 });
          },
          onMeetingLog: (tag: string, message: string): void => {
            console.info(`[MeetingPage] [${tag}] ${message}`);
            if (tag.startsWith('JS(') || tag === 'HTTP') {
              this.appendDiag(`[${tag}] ${message}`);
            }
          }
        }
      })

      if (this.diagLines.length > 0) {
        Column({ space: 2 }) {
          ForEach(this.diagLines, (item: string, idx: number) => {
            Text(item)
              .fontSize(10)
              .fontColor('#FCA5A5')
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }, (item: string, idx: number) => `${idx}_${item}`)
        }
        .width('100%')
        .padding({ left: 10, right: 10, top: 36, bottom: 6 })
        .backgroundColor('#AA111827')
        .hitTestBehavior(HitTestMode.None)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#14161A')
  }
}
