import { emitter } from "@kit.BasicServicesKit"
import { InitDatabase, PageParam, Time as time} from 'utils'
import { promptAction, router } from "@kit.ArkUI"
import { accountCategory, BillController, iconMap, Transaction } from "billfeature"

function getDate(year:number) {
  let day: string[] = ['日','一','二','三','四','五','六']
  let nowDate: Date = new Date()
  let allDate: time[] = []
  for(let month = 0;month < 12;month++){
    for(let date = 1;date < 32;date++){
      nowDate.setFullYear(year, month, date)
      let today: time = new time(nowDate.getUTCFullYear().toString(), (nowDate.getMonth()+1).toString(), nowDate.getDate().toString(), nowDate.getDay(), day[nowDate.getDay()])
      allDate.push(today)
    }
  }
  return allDate
}
function day(year: number,month: number): (time | string)[] {
  let result: (time | string)[] = [];
  let temp: number[] = [];
  let allDay: time[] = chooseDay(year, month);
  let flagIndex: number = 0;
  let index: number = 0;
  for (let i = 0; i < 42; i++) {
    temp[i] = i + 1;
  }

  flagIndex = findIndex(allDay, temp);

  for (let i = 0; i < 42; i++) {
    if (i >= flagIndex && i < flagIndex + allDay.length) {
      result[i] = allDay[index];
      index++;
    } else {
      result[i] = '';
    }
  }

  const seen = new Set<string>();
  const uniqueResult: (time | string)[] = [];
  for (const item of result) {
    if (typeof item === 'string' || !seen.has(item.day)) {
      uniqueResult.push(item);
      if (typeof item !== 'string') {
        seen.add(item.day);
      }
    }
  }

  return uniqueResult;
}
function findIndex(allDay: time[], temp: number[]) {
  for(let item of allDay){
    for(let i = 0;i < 42;i++){
      if(Number(item.day) == 1 && temp[i] % 7 == item.day_person)
        return i
    }
  }
  return 0
}
function chooseDay(nowYear: number, nowMonth: number):time[] {
  const time: time[] = getDate(nowYear)
  let monthDay: time[] = []
  for(let item of time){
    if(Number(item.month) == nowMonth){
      monthDay.push(item)
    }
  }
  return monthDay
}

interface DaySummary {
  income: number
  expense: number
}


@Builder
export function MyCalendarBuilder(value: object) {
  NavDestination() {
    MyCalendar()
  }
  .hideTitleBar(true)
}
@Component
export struct MyCalendar {
  @State timeFormat: string = ''
  @State dateArray: string[] = ['一', '二', '三', '四', '五', '六', '日']

  // 日期相关数据
  nowDate: Date = new Date()
  @State nowMonth: number = this.nowDate.getMonth()+1
  @State nowDay: number = this.nowDate.getDate()
  @State nowYear: number = this.nowDate.getUTCFullYear()
  @State Month: number = 0
  @State Year: number = 0
  @State TimeArray: (time | string)[] = day(this.nowYear, this.nowMonth)
  private readonly SWIPE_THRESHOLD: number = 50; // 滑动距离阈值

  currentDate: Date = new Date()
  @State currentMonth: number = this.currentDate.getMonth()+1
  @State currentDay: number = this.currentDate.getDate()
  @State currentYear: number = this.currentDate.getUTCFullYear()

  // 滑动日历相关数据
  @State offsetX: number = 0
  @State offsetY: number = 0
  @State positionX: number = 0;
  @State positionY: number = 0;

  // 下方操作栏相关数据
  @State messageHeight: number = 220
  private dragStartHeight: number = 0

  @State @Watch('handleChange') currentMsgDate: Date = new Date()

  @State listData: Transaction[] = []

  @State moneyForGet: string = '0'
  @State moneyForGive: string = '0'

  @State pageParam: PageParam = new PageParam(20, 1)
  private hasRegisteredSyncEvent: boolean = false
  @State daySummaryMap: Record<string, DaySummary> = {}

  private handleChange() {
    this.getTheCurrentListData(this.currentMsgDate)
  }

  private changeMonth(step: number) {
    let newMonth = this.nowMonth + step;
    let newYear = this.nowYear;

    // 处理跨年逻辑
    if (newMonth > 12) {
      newYear++;
      newMonth = 1;
    } else if (newMonth < 1) {
      newYear--;
      newMonth = 12;
    }

    // 更新状态
    this.nowMonth = newMonth;
    this.nowYear = newYear;
    this.timeFormat = `${newYear}年${newMonth}月`;
    this.TimeArray = day(newYear, newMonth);
    this.updateMonthDailySummary(newYear, newMonth)
  }

  private getDateKey(year: number, month: number, day: number): string {
    const monthText = month.toString().padStart(2, '0')
    const dayText = day.toString().padStart(2, '0')
    return `${year}-${monthText}-${dayText}`
  }

  private formatMoney(value: number): string {
    return `￥${value.toFixed(2)}`
  }

  private getDaySummary(item: time): DaySummary | undefined {
    const key = this.getDateKey(Number(item.year), Number(item.month), Number(item.day))
    return this.daySummaryMap[key]
  }

  private hasDayIncome(item: time): boolean {
    const summary = this.getDaySummary(item)
    return summary !== undefined && summary.income > 0
  }

  private hasDayExpense(item: time): boolean {
    const summary = this.getDaySummary(item)
    return summary !== undefined && summary.expense > 0
  }

  private isDataReady(): boolean {
    return !!InitDatabase.contactDataRdbStore && !!BillController.transactionController
  }

  private getDayIncome(item: time): string {
    const summary = this.getDaySummary(item)
    return summary ? this.formatMoney(summary.income) : ''
  }

  private getDayExpense(item: time): string {
    const summary = this.getDaySummary(item)
    return summary ? this.formatMoney(summary.expense) : ''
  }

  private updateMonthDailySummary(year: number, month: number): void {
    if (!this.isDataReady()) {
      return
    }
    const start = new Date(year, month - 1, 1, 0, 0, 0, 0).getTime()
    const end = new Date(year, month, 0, 23, 59, 59, 999).getTime()
    const incomeRes = BillController.transactionController.searchBills(0, undefined, start, end)
    const expenseRes = BillController.transactionController.searchBills(1, undefined, start, end)
    const map: Record<string, DaySummary> = {}

    if (incomeRes.success) {
      const list = incomeRes.data as Transaction[]
      list.forEach((bill: Transaction) => {
        const date = new Date(bill.date)
        const key = this.getDateKey(date.getFullYear(), date.getMonth() + 1, date.getDate())
        if (!map[key]) {
          const initSummary: DaySummary = { income: 0, expense: 0 }
          map[key] = initSummary
        }
        map[key].income += bill.amount
      })
    }

    if (expenseRes.success) {
      const list = expenseRes.data as Transaction[]
      list.forEach((bill: Transaction) => {
        const date = new Date(bill.date)
        const key = this.getDateKey(date.getFullYear(), date.getMonth() + 1, date.getDate())
        if (!map[key]) {
          const initSummary: DaySummary = { income: 0, expense: 0 }
          map[key] = initSummary
        }
        map[key].expense += bill.amount
      })
    }

    this.daySummaryMap = map
  }

  aboutToAppear(): void {
    const date: Date = new Date()
    this.timeFormat = `${date.getFullYear()}年${date.getMonth()+1}月`
    if (!this.hasRegisteredSyncEvent) {
      let innerEvent: emitter.InnerEvent = {
        eventId: 3
      }
      emitter.on(innerEvent, () => {
        console.log(`userChange: 接收到信息, 开始初始化数据`);
        this.getTheCurrentListData(this.currentMsgDate)
        this.getAllData()
        this.updateMonthDailySummary(this.nowYear, this.nowMonth)
      })
      innerEvent = {
        eventId: 4
      }
      emitter.on(innerEvent, () => {
        console.log(`userChange: 接收到新增账单事件, 开始刷新数据`);
        this.getTheCurrentListData(this.currentMsgDate)
        this.getAllData()
        this.updateMonthDailySummary(this.nowYear, this.nowMonth)
      })
      this.hasRegisteredSyncEvent = true
    }

    // 初始化数据
    this.getTheCurrentListData(this.currentMsgDate)
    this.getAllData()
    this.updateMonthDailySummary(this.nowYear, this.nowMonth)
  }

  // 测试查询全部数据
  getAllData() {
    if (!this.isDataReady()) {
      return
    }
    const res = BillController.transactionController.getBillList()
    console.log(`userInfo: 当前查询的结果为: ${JSON.stringify(res)}`)
  }


  // 获取当天数据
  getTheCurrentListData(date: Date) {
    if (!this.isDataReady()) {
      return
    }
    const res = BillController.transactionController.getBillListByPage(this.pageParam, date)
    console.log(`userInfo: 当前查询的结果为: ${JSON.stringify(res)}`)
    if(res.success) {
      this.listData = res.data as Transaction[]
      this.moneyForGet = this.listData.reduce((acc, val) => val.type === 0 ? acc + val.amount : acc, 0).toFixed(2)
      this.moneyForGive = this.listData.reduce((acc, val) => val.type === 1 ? acc + val.amount : acc, 0).toFixed(2)
    } else {
      promptAction.openToast({
        message: '获取数据失败，请联系管理员',
        duration: 2000
      }).catch(() => {
        // TODO: Implement error handling.
        console.log('userInfo: 弹窗打开失败，弹窗标识: index1')
      })
    }
  }

  @Builder
  myHeaderBuilder() {
    Row() {
      Row() {
        SymbolGlyph($r('sys.symbol.list_square'))
          .fontSize(30)
          .onClick(() => {
            console.log(`userChange: 开始发送信息`)
            let innerEvent: emitter.InnerEvent = {
              eventId: 1
            }
            emitter.emit(innerEvent)
          })
        Text(this.timeFormat)
          .fontSize(20)
          .margin({
            left: 15
          })
      }
      SymbolGlyph($r('sys.symbol.calendar'))
        .fontSize(25)
        .onClick(() => {
          this.currentMsgDate = new Date()
        })
    }
    .justifyContent(FlexAlign.SpaceBetween)
    .zIndex(11)
    .padding({
      left: 20,right: 20,top: 10, bottom: 10
    })
    .width('100%')
    .height(70)
    .backgroundColor(Color.White)
    .shadow({
      radius: 8,
      color: 'rgba(0, 0, 0, 0.1)',
      offsetY: 4
    })
  }


  build(){
    Navigation(){
      this.myHeaderBuilder()
      // 日历组件
      Column() {
        Row() {
          ForEach(this.dateArray, (item: string, index: number) => {
            Text(item)
              .fontSize(15)
          }, (item: string) => item)
        }
        .justifyContent(FlexAlign.SpaceBetween)
        .padding({left: 10,right:10})
        .width('100%')
        .layoutWeight(1)
        Grid() {
          ForEach(this.TimeArray, (item: time) => {
            GridItem(){
              if(item.day) {
                Column() {
                  Text(item.day)
                    .fontWeight(FontWeight.Medium)
                    .fontSize(13)
                    .fontColor(
                      // 判断是否是当天
                      (Number(item.year) === this.currentYear &&
                        Number(item.month) === this.currentMonth &&
                        Number(item.day) === this.currentDay)
                        ? // 当天分支
                        (this.currentMsgDate !== null &&
                          Number(item.year) === this.currentMsgDate.getFullYear() &&
                          Number(item.month) === this.currentMsgDate.getMonth() + 1 &&
                          Number(item.day) === this.currentMsgDate.getDate())
                          ? Color.White                // 当天且选中 → 白色字体
                          : '#3c6ffc'                  // 当天未选中 → 蓝色字体
                        : // 非当天分支
                        (this.currentMsgDate !== null &&
                          Number(item.year) === this.currentMsgDate.getFullYear() &&
                          Number(item.month) === this.currentMsgDate.getMonth() + 1 &&
                          Number(item.day) === this.currentMsgDate.getDate())
                          ? Color.Black                // 非当天选中 → 黑色字体
                          : Color.Black                // 普通 → 黑色字体
                    )
                  if (this.hasDayIncome(item)) {
                    Text(`+${this.getDayIncome(item)}`)
                      .fontSize(9)
                      .fontColor('#2ecc71')
                      .maxLines(1)
                  }
                  if (this.hasDayExpense(item)) {
                    Text(`-${this.getDayExpense(item)}`)
                      .fontSize(9)
                      .fontColor('#ff6b6b')
                      .maxLines(1)
                  }
                }
                .backgroundColor(
                  // 当天且选中 → 蓝色背景
                  (Number(item.year) === this.currentYear &&
                    Number(item.month) === this.currentMonth &&
                    Number(item.day) === this.currentDay) &&
                    (this.currentMsgDate !== null &&
                      Number(item.year) === this.currentMsgDate.getFullYear() &&
                      Number(item.month) === this.currentMsgDate.getMonth() + 1 &&
                      Number(item.day) === this.currentMsgDate.getDate())
                    ? '#3c6ffc'
                    : // 当天未选中 → 白色背景
                    (Number(item.year) === this.currentYear &&
                      Number(item.month) === this.currentMonth &&
                      Number(item.day) === this.currentDay)
                      ? Color.White
                      : // 其他情况 → 白色背景
                      Color.White
                )
                .border({
                  width: (this.currentMsgDate !== null &&
                    Number(item.year) === this.currentMsgDate.getFullYear() &&
                    Number(item.month) === this.currentMsgDate.getMonth() + 1 &&
                    Number(item.day) === this.currentMsgDate.getDate()) ? 1 : 0,
                  color: '#3c6ffc',
                  style: BorderStyle.Solid
                })
                .justifyContent(FlexAlign.Center)
                .borderRadius(10)
                .onClick(() => {
                  // 注意：Date 的月份是从 0 开始的，所以 item.month 需要减 1
                  const selectedDate = new Date(
                    Number(item.year),
                    Number(item.month) - 1,
                    Number(item.day)
                  );
                  this.currentMsgDate = selectedDate;
                  console.log(`选中日期：${selectedDate.toLocaleDateString()}`);
                })
                .width(47)
                .height(58)
              } else {
                Column()
                  .width(47)
                  .height(58)
                  .backgroundColor(Color.Transparent)  // 显式透明，避免继承白色背景
              }
            }
          })
        }
        .rowsTemplate('1fr 1fr 1fr 1fr 1fr 1fr')
        .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
        .rowsGap(10)
        .columnsGap(4)
        .layoutWeight(9)
      }
      .padding({
        top: 10,
        bottom: 20,
        left: 10,
        right: 10
      })
      .translate({ })
      .width('100%')
      .height(420)
      .translate({ x: this.offsetX, y: this.offsetY, z: 0 })
      .gesture(
        PanGesture(new PanGestureOptions({
          fingers: 1,
          direction: PanDirection.Horizontal // 限定水平方向
        }))
          .onActionStart(() => {
            console.info('Pan start');
          })
          .onActionUpdate((event: GestureEvent) => {
            // 只处理水平滑动
            this.offsetX = event.offsetX;
          })
          .onActionEnd((event: GestureEvent) => {
            // 判断滑动方向
            if (this.offsetX > this.SWIPE_THRESHOLD) {
              // 向右滑动：切换到上个月
              this.changeMonth(-1);
            } else if (this.offsetX < -this.SWIPE_THRESHOLD) {
              // 向左滑动：切换到下个月
              this.changeMonth(1);
            }

            // 重置滑动位置
            this.offsetX = 0;
            this.positionX = 0;
          })
      )
      // 新增按钮
      SymbolGlyph($r('sys.symbol.plus'))
        .padding(20)
        .backgroundColor('#4ecdc4')
        .fontColor([Color.White])
        .fontSize(20)
        .position({
          bottom: 20,
          right: 20
        })
        .fontWeight(FontWeight.Bolder)
        .borderRadius(50)
        .zIndex(9899)
        .onClick(() => {
          let innerEvent: emitter.InnerEvent = {
            eventId: 2
          }
          emitter.emit(innerEvent)
        })

      // 弹窗组件
      Column() {
        Line()
          .width(70)
          .height(5)
          .backgroundColor(Color.Gray)
          .borderRadius(5)
          .gesture(
            PanGesture(new PanGestureOptions({
              fingers: 1,
              direction: PanDirection.Vertical
            }))
              .onActionStart(() => {
                console.log(`userInfo: 开始滑动上下高度`)
                this.dragStartHeight = this.messageHeight;
              })
              .onActionUpdate((event: GestureEvent) => {
                console.log(`userInfo: 当前滑动距离为: ${event.offsetY}`);
                // 用起始高度减去累积偏移量
                let tempHeight = this.dragStartHeight - event.offsetY;
                // 限制范围（可选）
                tempHeight = Math.min(Math.max(tempHeight, 100), 500);
                this.messageHeight = tempHeight;
                console.log(`userInfo: 当前高度更新为: ${tempHeight}`);
              })
          )
          .margin({
            bottom: 10
          })
        // 当天详情头部
        Row() {
          // 左侧
          Text(`${(this.currentMsgDate.getMonth()+1).toString()}月${this.currentMsgDate.getDate().toString()}日 明细`)
            .fontSize(19)
            .fontWeight(FontWeight.Bold)
          // 右侧
          Text() {
            Span(`收入 ${this.formatMoney(Number(this.moneyForGet))}   `)
              .fontColor('#ff2ed6a6')
            Span(`支出 ${this.formatMoney(Number(this.moneyForGive))}`)
          }
          .fontSize(14)
        }
        .justifyContent(FlexAlign.SpaceBetween)
        .width('100%')
        .height(40)
        List() {
          ForEach(this.listData, (item: Transaction) => {
            ListItem() {
              Row() {
                Row() {
                  SymbolGlyph(iconMap[item.category])
                    .padding(10)
                    .backgroundColor('#f0f0f0')
                    .fontSize(20)
                    .borderRadius(30)
                    .fontColor([item.type === 0 ? '#2ecc71' : '#ff858585'])
                  Column() {
                    Text(item.title)
                      .fontSize(18)
                    Text() {
                      Span(`${new Date(item.date)?.getHours()}:${new Date(item.date)?.getMinutes()}`)
                      Span(` · `)
                      Span(accountCategory[item.accountCategory].name)
                    }
                    .fontColor(15)
                    .fontColor(Color.Gray)
                  }
                  .alignItems(HorizontalAlign.Start)
                  .margin({left: 10})
                }
                Text(item.type === 0 ? `+${this.formatMoney(item.amount)}` : `-${this.formatMoney(item.amount)}`)
                  .fontColor(item.type === 0 ? '#2ecc71' : '#ff6b6b')
              }
              .justifyContent(FlexAlign.SpaceBetween)
              .width('100%')
              .height(70)
            }
          })
        }.width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .listDirection(Axis.Vertical)
        .divider({ strokeWidth: 1, color: '#ffb1afaf' })
      }
      .position({
        bottom: 0
      })
      .zIndex(10)
      .padding(20)
      .width('100%')
      .height(this.messageHeight)
      .backgroundColor(Color.White)
      .borderRadius({
        topLeft: 30
      })
      .shadow({ radius: 8, color: 'rgba(0,0,0,0.1)', offsetY: -4 })
    }
    .backgroundColor('#f5f5f5')
    .width('100%')
    .height('100%')
  }
}
