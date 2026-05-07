import { router } from '@kit.ArkUI';

@Entry
@Component
struct Splash {
  private timerId: number = -1;

  aboutToAppear(): void {
    this.timerId = setTimeout(() => {
      this.goNextPage();
    }, 1500);
  }

  aboutToDisappear(): void {
    if (this.timerId !== -1) {
      clearTimeout(this.timerId);
      this.timerId = -1;
    }
  }

  private goNextPage(): void {
    // 预留启动分流位置：后续如加入登录模块，可在这里按登录状态跳转 Login 或 Index。
    router.replaceUrl({
      url: 'pages/Index'
    }).catch((err: Error) => {
      console.error(`Splash: 跳转首页失败，原因：${JSON.stringify(err)}`);
    });
  }

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          direction: GradientDirection.Bottom,
          colors: [['#f1fbf7', 0.0], ['#ffffff', 0.52], ['#e4f6ef', 1.0]]
        });

      Column() {
        Column({ space: 18 }) {
          Image($r('app.media.app_icon'))
            .width(108)
            .height(108)
            .borderRadius(28)
            .shadow({
              radius: 20,
              color: 'rgba(46, 139, 87, 0.18)',
              offsetY: 8
            });

          Text($r('app.string.app_name'))
            .fontSize(34)
            .fontWeight(FontWeight.Bold)
            .fontColor('#176b4d');

          Text('记录收支，理清生活')
            .fontSize(17)
            .fontColor('#4d7f69');
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .width('100%');

        Text('HarmonyOS 个人账单管理系统')
          .fontSize(13)
          .fontColor('#6f8f82')
          .margin({ bottom: 34 });
      }
      .width('100%')
      .height('100%')
      .padding({ left: 24, right: 24 });
    }
    .width('100%')
    .height('100%');
  }
}
