import {
  BillManagement, MyCalendar,
  MyDocPlaintextAndPencil,
  MyForm, OperationLogPage
} from 'uicomponent';
import { emitter } from '@kit.BasicServicesKit';
import { InitDatabase } from 'utils';

@Entry
@Component
struct Index {
  @State currentIndex: number = 0;
  @State isShowSide: boolean = false;
  @State sideBar: number = 0;
  tabsController: TabsController = new TabsController();
  @Provide('billPathStack') billPathStack: NavPathStack = new NavPathStack();
  @State isLoading: boolean = true;
  @State reportRefreshSignal: number = 0;

  @Builder
  mapPage(name: string, params: object) {
    if (name === 'BillManagement') {
      BillManagement();
    } else if (name === 'OperationLog') {
      OperationLogPage();
    }
  }

  @Builder
  CustomTabBar(customIcon: Resource, customText: string, index: number) {
    Column() {
      SymbolGlyph(customIcon)
        .size({ width: 20, height: 20 })
        .fontColor(this.currentIndex === index ? ['#4ecdc4'] : [Color.Black]);
      Text(customText)
        .fontSize(12)
        .fontColor(this.currentIndex === index ? '#4ecdc4' : Color.Black)
        .margin({ top: 3 });
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .width(40)
    .height(80);
  }

  aboutToAppear(): void {
    let innerEvent: emitter.InnerEvent = {
      eventId: 1
    };
    emitter.on(innerEvent, () => {
      this.isShowSide = !this.isShowSide;
      setTimeout(() => {
        this.sideBar = this.isShowSide ? 240 : 0;
      }, 50);
    });

    innerEvent = {
      eventId: 2
    };
    emitter.on(innerEvent, () => {
      this.tabsController.changeIndex(1);
    });

    let timer: number = -1;
    timer = setInterval(() => {
      if (InitDatabase.contactDataRdbStore) {
        clearInterval(timer);
        let initEvent: emitter.InnerEvent = {
          eventId: 3
        };
        emitter.emit(initEvent);
        let refreshEvent: emitter.InnerEvent = {
          eventId: 4
        };
        emitter.emit(refreshEvent);
        this.isLoading = false;
      }
    }, 500);
  }

  build() {
    Navigation(this.billPathStack) {
      Stack() {
        if (this.isLoading) {
          Column() {
            LoadingProgress()
              .width(50)
              .height(50)
              .color('#007DFF');

            Text('正在加载...')
              .fontSize(14)
              .fontColor('#999')
              .margin({ top: 12 });
          }
          .width('100%')
          .height('100%')
          .zIndex(999)
          .justifyContent(FlexAlign.Center);
        }

        Tabs({ controller: this.tabsController }) {
          TabContent() {
            MyCalendar();
          }.tabBar(this.CustomTabBar($r('sys.symbol.calendar'), '日历', 0));
          TabContent() {
            MyDocPlaintextAndPencil();
          }.tabBar(this.CustomTabBar($r('sys.symbol.doc_plaintext_and_pencil'), '记账', 1));
          TabContent() {
            MyForm({ refreshSignal: this.reportRefreshSignal });
          }.tabBar(this.CustomTabBar($r('sys.symbol.form'), '报告', 2));
        }
        .onChange(val => {
          this.currentIndex = val;
          if (val === 2) {
            this.reportRefreshSignal++;
          }
        })
        .scrollable(false)
        .animationDuration(0)
        .barPosition(BarPosition.End)
        .width('100%')
        .height('100%')
        .zIndex(0);

        if (this.isShowSide) {
          Stack()
            .width('100%')
            .height('100%')
            .backgroundColor(Color.Black)
            .opacity(0.3)
            .onClick(() => {
              this.sideBar = 0;
              setTimeout(() => {
                this.isShowSide = false;
              }, 200);
            })
            .zIndex(1);

          Column() {
            List({ space: 10 }) {
              ListItem() {
                Row() {
                  Row({ space: 12 }) {
                    SymbolGlyph($r('sys.symbol.doc_plaintext_and_pencil'))
                      .fontSize(20)
                      .fontColor(['#2a2a2a']);
                    Text('账单管理')
                      .fontSize(22)
                      .fontWeight(FontWeight.Medium)
                      .fontColor('#1f1f1f');
                  }
                  Row() {
                    SymbolGlyph($r('sys.symbol.chevron_forward'))
                      .fontSize(16)
                      .fontColor(['#9aa0a6']);
                  }
                }
                .width('100%')
                .height(72)
                .justifyContent(FlexAlign.SpaceBetween)
                .alignItems(VerticalAlign.Center)
                .padding({ left: 16, right: 14 })
                .backgroundColor('#f7f8fa')
                .borderRadius(12)
                .onClick(() => {
                  this.billPathStack.pushPath({ name: 'BillManagement' });
                });
              }
              ListItem() {
                Row() {
                  Row({ space: 12 }) {
                    SymbolGlyph($r('sys.symbol.airplane_fill'))
                      .fontSize(20)
                      .fontColor(['#2a2a2a']);
                    Text('操作日志')
                      .fontSize(22)
                      .fontWeight(FontWeight.Medium)
                      .fontColor('#1f1f1f');
                  }
                  Row() {
                    SymbolGlyph($r('sys.symbol.chevron_forward'))
                      .fontSize(16)
                      .fontColor(['#9aa0a6']);
                  }
                }
                .width('100%')
                .height(72)
                .justifyContent(FlexAlign.SpaceBetween)
                .alignItems(VerticalAlign.Center)
                .padding({ left: 16, right: 14 })
                .backgroundColor('#f7f8fa')
                .borderRadius(12)
                .onClick(() => {
                  this.billPathStack.pushPath({ name: 'OperationLog' });
                });
              }
            }
            .listDirection(Axis.Vertical)
            .scrollBar(BarState.Off)
            .width('100%')
            .padding({ left: 10, right: 10, top: 10 })
            .height('100%');
          }
          .zIndex(2)
          .width(this.sideBar)
          .height('100%')
          .backgroundColor(Color.White)
          .position({ left: 0 })
          .animation({
            duration: 200,
            curve: Curve.EaseInOut,
            playMode: PlayMode.Normal
          });
        }
      }
      .width('100%')
      .height('100%');
    }
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .hideTitleBar(true)
    .mode(NavigationMode.Stack)
    .navDestination(this.mapPage);
  }
}
