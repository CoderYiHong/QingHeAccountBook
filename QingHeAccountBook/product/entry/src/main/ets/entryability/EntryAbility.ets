import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { InitDatabase } from 'utils';
import { BillController } from 'billfeature';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  async onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): Promise<void> {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'BillApp', 'Failed to set color mode. Cause: %{public}s', JSON.stringify(err));
    }

    console.log('InitDatabase: 开始初始化数据库');
    InitDatabase.createNow(this.context);
    BillController.initBillController();
    hilog.info(DOMAIN, 'BillApp', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'BillApp', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, 'BillApp', 'Ability onWindowStageCreate');

    windowStage.loadContent('pages/Splash', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'BillApp', 'Failed to load page. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'BillApp', 'Home page loaded.');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'BillApp', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, 'BillApp', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, 'BillApp', 'Ability onBackground');
  }
}
