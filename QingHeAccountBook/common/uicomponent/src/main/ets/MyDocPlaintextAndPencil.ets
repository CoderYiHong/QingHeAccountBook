import { promptAction, SymbolGlyphModifier } from '@kit.ArkUI';
import { BillController, expenditureCategoryCodes, incomeCategoryCodes } from 'billfeature';
import { emitter } from '@kit.BasicServicesKit';

interface SymbolIcon {
  selectOption: SelectOption,
  icon: Resource
}

@Builder
export function MyDocPlaintextAndPencilBuilder(data: object) {
  NavDestination() {
    MyDocPlaintextAndPencil();
  }
  .hideTitleBar(true);
}

@Component
export struct MyDocPlaintextAndPencil {
  @State buttonSelected: number = 0;
  @State billMoney: number = 0;
  @State billType: string[] = ['餐饮', '交通', '购物', '娱乐', '住房', '生活用品', '医疗', '学习', '通讯', '生活缴费'];
  @State billTypeForGet: string[] = ['工资', '兼职', '奖金', '生活费'];
  @State billChannel: SymbolIcon[] = [
    { selectOption: { value: '微信', symbolIcon: new SymbolGlyphModifier($r('sys.symbol.wechat')) }, icon: $r('sys.symbol.wechat') },
    { selectOption: { value: '支付宝', symbolIcon: new SymbolGlyphModifier($r('sys.symbol.wallet_fill')) }, icon: $r('sys.symbol.wallet_fill') },
    { selectOption: { value: '银行卡', symbolIcon: new SymbolGlyphModifier($r('sys.symbol.bank_card')) }, icon: $r('sys.symbol.bank_card') },
    { selectOption: { value: '现金', symbolIcon: new SymbolGlyphModifier($r('sys.symbol.wallet_fill')) }, icon: $r('sys.symbol.wallet_fill') }
  ];
  @State billTitle: string = '';
  @State tempMoney: string = '';
  @State selectType: number = -1;
  @State billChannelSelect: number = 0;
  @State hasSelectedAccount: boolean = false;
  @State billChannelSelectText: ResourceStr = '请选择账户';
  @State selectedDate: Date = new Date();
  @State hasSelectedDate: boolean = false;
  @State billNote: string = '';

  private showToast(message: string): void {
    promptAction.openToast({
      message: message,
      duration: 2000
    }).catch(() => {
      console.error('AddBill: toast failed');
    });
  }

  private changeBillType(index: number): void {
    this.buttonSelected = index;
    this.selectType = -1;
  }

  private reset(): void {
    this.buttonSelected = 0;
    this.billMoney = 0;
    this.tempMoney = '';
    this.billTitle = '';
    this.selectType = -1;
    this.billChannelSelect = 0;
    this.hasSelectedAccount = false;
    this.billChannelSelectText = '请选择账户';
    this.selectedDate = new Date();
    this.hasSelectedDate = false;
    this.billNote = '';
  }

  private updateMoney(): void {
    this.billMoney = Number(this.tempMoney);
  }

  private validateBillForm(): string {
    const amountText = this.tempMoney.trim();
    if (amountText.length === 0) {
      return '请输入账单金额';
    }

    const amount = Number(amountText);
    if (Number.isNaN(amount) || amount <= 0) {
      return '金额必须大于 0';
    }

    if (this.selectType < 0) {
      return '请选择账单分类';
    }

    if (!this.hasSelectedAccount) {
      return '请选择账户';
    }

    if (!this.hasSelectedDate) {
      return '请选择账单日期';
    }

    if (this.billTitle.trim().length === 0) {
      return '请输入账单标题';
    }

    this.billMoney = amount;
    return '';
  }

  private getSelectedDateText(): string {
    if (!this.hasSelectedDate) {
      return '请选择账单日期';
    }
    const date = this.selectedDate;
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    const hour = date.getHours().toString().padStart(2, '0');
    const minute = date.getMinutes().toString().padStart(2, '0');
    return `${date.getFullYear()}-${month}-${day} ${hour}:${minute}`;
  }

  @Builder
  private myHeaderBuilder() {
    Row() {
      Text('记一笔')
        .fontColor(Color.White)
        .fontSize(25);
      SymbolGlyph();
    }
    .padding({ left: 20, right: 20 })
    .width('100%')
    .height(70)
    .backgroundColor('#4ecdc4')
    .justifyContent(FlexAlign.SpaceBetween)
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.1)',
      offsetY: 4
    });
  }

  build() {
    Column() {
      this.myHeaderBuilder();
      Column({ space: 20 }) {
        Row({ space: 10 }) {
          Button('收入')
            .layoutWeight(1)
            .shadow({
              radius: this.buttonSelected === 0 ? 20 : 8,
              color: this.buttonSelected === 0 ? '#c5eae7' : 'rgba(0, 0, 0, 0.1)',
              offsetY: this.buttonSelected === 0 ? 20 : 8,
              offsetX: 4
            })
            .backgroundColor(this.buttonSelected === 0 ? '#c5eae7' : Color.White)
            .fontColor('#4ecdc4')
            .onClick(() => {
              this.changeBillType(0);
            });
          Button('支出')
            .layoutWeight(1)
            .shadow({
              radius: this.buttonSelected === 1 ? 20 : 8,
              color: this.buttonSelected === 1 ? '#c5eae7' : 'rgba(0, 0, 0, 0.1)',
              offsetY: this.buttonSelected === 1 ? 20 : 8,
              offsetX: 4
            })
            .backgroundColor(this.buttonSelected === 1 ? '#c5eae7' : Color.White)
            .fontColor('#4ecdc4')
            .onClick(() => {
              this.changeBillType(1);
            });
        }
        .width('100%');

        Row() {
          Text('￥')
            .fontSize(25)
            .fontColor('#4ecdc4')
            .fontWeight(FontWeight.Bold);
          TextInput({ text: this.tempMoney, placeholder: '0.00' })
            .width('70%')
            .padding(5)
            .fontSize(30)
            .fontColor('#4ecdc4')
            .backgroundColor(Color.Transparent)
            .onChange((val: string) => {
              this.tempMoney = val;
              this.updateMoney();
            })
            .onSubmit(() => {
              this.updateMoney();
            })
            .onBlur(() => {
              this.updateMoney();
            })
            .fontWeight(FontWeight.Bold);
        }
        .margin({
          left: Math.trunc(this.billMoney).toString().length >= 4 ? 60 : 90
        });

        Column() {
          Text('分类')
            .fontColor('#4ecdc4')
            .backgroundColor('#f5f5f5')
            .position({ top: -14, left: 20 })
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .fontSize(15)
            .zIndex(999);
          Grid() {
            if (this.buttonSelected === 1) {
              ForEach(this.billType, (item: string, index: number) => {
                GridItem() {
                  Button(item)
                    .border({
                      style: BorderStyle.Solid,
                      color: this.selectType === index ? '#4ecdc4' : '#ffc3c3c3',
                      radius: 30
                    })
                    .fontColor(this.selectType === index ? '#4ecdc4' : '#ff868585')
                    .backgroundColor(this.selectType === index ? '#e4f1f0' : '#fff')
                    .onClick(() => {
                      this.selectType = index;
                    });
                }
              });
            } else {
              ForEach(this.billTypeForGet, (item: string, index: number) => {
                GridItem() {
                  Button(item)
                    .border({
                      style: BorderStyle.Solid,
                      color: this.selectType === index ? '#4ecdc4' : '#ffc3c3c3',
                      radius: 30
                    })
                    .fontColor(this.selectType === index ? '#4ecdc4' : '#ff868585')
                    .backgroundColor(this.selectType === index ? '#e4f1f0' : '#fff')
                    .onClick(() => {
                      this.selectType = index;
                    });
                }
              });
            }
          }
          .width('100%')
          .height(100)
          .columnsTemplate('1fr 1fr 1fr 1fr')
          .rowsTemplate(this.buttonSelected === 0 ? '1fr' : '1fr 1fr')
          .rowsGap(20);
        }

        Row({ space: 20 }) {
          Text('账户')
            .fontColor('#4ecdc4')
            .backgroundColor('#f5f5f5')
            .position({ top: -14, left: 20 })
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .fontSize(15)
            .zIndex(999);
          Select(this.billChannel.map((item) => item.selectOption))
            .avoidance(AvoidanceMode.COVER_TARGET)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            .backgroundColor(Color.White)
            .border({ width: 1, color: '#ffc3c3c3', radius: 5 })
            .selected(this.billChannelSelect)
            .value(this.billChannelSelectText)
            .onSelect((index: number, value: string) => {
              this.billChannelSelect = index;
              this.hasSelectedAccount = true;
              this.billChannelSelectText = value;
            });
          Text('日期')
            .fontColor('#4ecdc4')
            .backgroundColor('#f5f5f5')
            .position({ top: -14, left: 150 })
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .fontSize(15)
            .zIndex(999);
          Button() {
            Row() {
              Text(this.getSelectedDateText());
              SymbolGlyph($r('sys.symbol.calendar'));
            }
            .justifyContent(FlexAlign.SpaceBetween)
            .width('100%');
          }
          .width(200)
          .backgroundColor(Color.White)
          .border({ width: 1, color: '#ffc3c3c3', radius: 5 })
          .padding({ left: 20, right: 20, top: 15, bottom: 15 })
          .onClick(() => {
            this.getUIContext().showDatePickerDialog({
              start: new Date('2000-01-01'),
              end: new Date('2100-12-31'),
              selected: this.selectedDate,
              showTime: true,
              alignment: DialogAlignment.Bottom,
              useMilitaryTime: false,
              dateTimeOptions: { hour: 'numeric', minute: '2-digit' },
              onDateAccept: (value: Date) => {
                this.selectedDate = value;
                this.hasSelectedDate = true;
              }
            });
          });
        }
        .width('100%');

        Row() {
          Text('标题')
            .fontColor('#4ecdc4')
            .backgroundColor('#f5f5f5')
            .position({ top: -14, left: 20 })
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .fontSize(15)
            .zIndex(999);
          TextInput({ text: this.billTitle, placeholder: '请输入账单标题' })
            .backgroundColor(Color.White)
            .border({ width: 1, color: '#ffc3c3c3', radius: 5 })
            .onChange((val: string) => {
              this.billTitle = val;
            });
        }
        .width('100%');

        Row() {
          Text('备注')
            .fontColor('#4ecdc4')
            .backgroundColor('#f5f5f5')
            .position({ top: -14, left: 20 })
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .fontSize(15)
            .zIndex(999);
          TextInput({ text: this.billNote, placeholder: '请输入备注（可选）' })
            .backgroundColor(Color.White)
            .border({ width: 1, color: '#ffc3c3c3', radius: 5 })
            .onChange((val: string) => {
              this.billNote = val;
            });
        }
        .width('100%');

        Button('保存')
          .fontColor(Color.White)
          .fontWeight(FontWeight.Bold)
          .backgroundColor('#4ecdc4')
          .width('100%')
          .borderRadius(30)
          .onClick(async () => {
            const validationMessage = this.validateBillForm();
            if (validationMessage.length > 0) {
              this.showToast(validationMessage);
              return;
            }

            const date = this.selectedDate;
            const categoryCodes = this.buttonSelected === 0 ? incomeCategoryCodes : expenditureCategoryCodes;
            const category = categoryCodes[this.selectType];
            const res = BillController.transactionController.addBill(
              this.buttonSelected,
              this.billMoney,
              category,
              this.billChannelSelect,
              date.getTime(),
              this.billTitle.trim(),
              this.billNote.trim()
            );

            if (res.success) {
              this.showToast('账单保存成功');
              this.reset();
              const innerEvent: emitter.InnerEvent = {
                eventId: 4
              };
              emitter.emit(innerEvent);
            } else {
              this.showToast(res.message || '账单保存失败');
            }
          });
      }
      .alignItems(HorizontalAlign.Center)
      .width('100%')
      .layoutWeight(1)
      .padding(20);
    }
    .backgroundColor('#f5f5f5')
    .width('100%')
    .height('100%');
  }
}
