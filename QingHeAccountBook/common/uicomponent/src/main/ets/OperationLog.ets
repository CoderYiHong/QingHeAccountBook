import { BillController, OperationLog, operationTypeMap } from 'billfeature';
import { promptAction } from '@kit.ArkUI';
import { emitter } from '@kit.BasicServicesKit';
import { InitDatabase } from 'utils';

@Builder
export function OperationLogBuilder(value: object) {
  NavDestination() {
    OperationLogPage();
  }
  .hideTitleBar(true);
}

@Component
export struct OperationLogPage {
  @Consume('billPathStack') billPathStack: NavPathStack;
  @State logs: OperationLog[] = [];
  @State loading: boolean = true;
  private hasRegisteredSyncEvent: boolean = false;

  private isDataReady(): boolean {
    return !!InitDatabase.contactDataRdbStore && !!BillController.transactionController;
  }

  aboutToAppear(): void {
    if (!this.hasRegisteredSyncEvent) {
      const innerEvent: emitter.InnerEvent = {
        eventId: 4
      };
      emitter.on(innerEvent, () => {
        this.loadLogs();
      });
      this.hasRegisteredSyncEvent = true;
    }
    this.loadLogs();
  }

  private loadLogs(): void {
    if (!this.isDataReady()) {
      this.loading = false;
      return;
    }
    this.loading = true;
    const res = BillController.transactionController.getOperationLogs(300);
    if (res.success && res.data) {
      this.logs = res.data as OperationLog[];
    } else {
      this.logs = [];
      promptAction.openToast({
        message: '操作日志加载失败',
        duration: 1600
      }).catch(() => {
        console.error('OperationLog: toast failed');
      });
    }
    this.loading = false;
  }

  private getDateText(time: number): string {
    const date = new Date(time);
    const year = date.getFullYear();
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    const hour = date.getHours().toString().padStart(2, '0');
    const minute = date.getMinutes().toString().padStart(2, '0');
    const second = date.getSeconds().toString().padStart(2, '0');
    return `${year}-${month}-${day} ${hour}:${minute}:${second}`;
  }

  private getTypeColor(type: number): string {
    if (type === 1) {
      return '#2ecc71';
    }
    if (type === 2) {
      return '#f39c12';
    }
    return '#ff6b6b';
  }

  @Builder
  private header() {
    Row() {
      Row({ space: 10 }) {
        SymbolGlyph($r('sys.symbol.chevron_backward'))
          .fontSize(20)
          .fontColor(['#1f1f1f'])
          .onClick(() => {
            this.billPathStack.pop();
          });
        Text('操作日志')
          .fontSize(22)
          .fontWeight(FontWeight.Bold);
      }
      SymbolGlyph($r('sys.symbol.arrow_clockwise'))
        .fontSize(20)
        .fontColor(['#4ecdc4'])
        .onClick(() => {
          this.loadLogs();
        });
    }
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
    .padding({ left: 16, right: 16, top: 14, bottom: 12 })
    .width('100%')
    .backgroundColor(Color.White)
    .shadow({ radius: 8, color: 'rgba(0,0,0,0.08)', offsetY: 2 });
  }

  @Builder
  private summary() {
    Column({ space: 8 }) {
      Text(`共 ${this.logs.length} 条操作日志`)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#1f1f1f');
      Text(this.logs.length > 0 ? `最近操作：${this.getDateText(this.logs[0].createdAt)}` : '暂无最近操作')
        .fontSize(13)
        .fontColor('#8d97a1');
    }
    .width('100%')
    .padding(14)
    .backgroundColor(Color.White)
    .borderRadius(16);
  }

  @Builder
  private logItem(item: OperationLog) {
    Column({ space: 8 }) {
      Row() {
        Text(operationTypeMap[item.logType] || '操作')
          .fontSize(12)
          .fontColor(Color.White)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor(this.getTypeColor(item.logType))
          .borderRadius(8);
        Text(this.getDateText(item.createdAt))
          .fontSize(12)
          .fontColor('#8d97a1');
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween);

      Text(item.message)
        .fontSize(15)
        .fontColor('#2f3741')
        .width('100%');

      if (item.transactionId && item.transactionId > 0) {
        Text(`账单ID：${item.transactionId}`)
          .fontSize(12)
          .fontColor('#8d97a1');
      }
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(14);
  }

  build() {
    Column({ space: 10 }) {
      this.header();
      this.summary();

      if (this.loading) {
        Column({ space: 10 }) {
          LoadingProgress()
            .width(36)
            .height(36)
            .color('#4ecdc4');
          Text('正在加载操作日志...')
            .fontSize(13)
            .fontColor('#8d97a1');
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center);
      } else if (this.logs.length === 0) {
        Column({ space: 10 }) {
          SymbolGlyph($r('sys.symbol.airplane_fill'))
            .fontSize(32)
            .fontColor(['#b6bec7']);
          Text('暂无操作日志')
            .fontSize(14)
            .fontColor('#8d97a1');
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center);
      } else {
        List({ space: 10 }) {
          ForEach(this.logs, (item: OperationLog) => {
            ListItem() {
              this.logItem(item);
            }
          }, (item: OperationLog) => `${item.id}-${item.createdAt}`);
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 2, right: 2 })
        .scrollBar(BarState.Off);
      }
    }
    .width('100%')
    .height('100%')
    .padding(10)
    .backgroundColor('#f4f6f8')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM]);
  }
}
