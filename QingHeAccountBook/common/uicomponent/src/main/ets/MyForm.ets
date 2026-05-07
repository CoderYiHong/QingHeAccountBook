import { BillController, categoryMap, Transaction } from 'billfeature'
import { promptAction } from '@kit.ArkUI'
import { emitter } from '@kit.BasicServicesKit'
import { InitDatabase } from 'utils'

interface WeekRange {
  start: Date
  end: Date
}

interface CategoryStat {
  name: string
  amount: number
  percent: number
}

interface WeeklyTrend {
  label: string
  income: number
  expenditure: number
}

interface ChartTapPoint {
  x: number
  y: number
}

function getWeekRangesOfMonth(date: Date = new Date()): WeekRange[] {
  const year = date.getFullYear()
  const month = date.getMonth()
  const monthStart = new Date(year, month, 1, 0, 0, 0, 0)
  const monthEnd = new Date(year, month + 1, 0, 23, 59, 59, 999)
  const weeks: WeekRange[] = []

  for (let index = 0; index < 5; index++) {
    const start = new Date(year, month, index * 7 + 1, 0, 0, 0, 0)
    const end = new Date(year, month, index * 7 + 7, 23, 59, 59, 999)
    if (start.getTime() > monthEnd.getTime()) {
      break
    }
    weeks.push({
      start: start.getTime() < monthStart.getTime() ? monthStart : start,
      end: end.getTime() > monthEnd.getTime() ? monthEnd : end
    })
  }

  return weeks
}

@Builder
export function MyFormBuilder(data: object) {
  NavDestination() {
    MyForm()
  }
  .hideTitleBar(true)
}

@Component
export struct MyForm {
  private readonly categoryCanvasWidth: number = 340
  private readonly categoryCanvasHeight: number = 190
  private readonly trendCanvasWidth: number = 340
  private readonly trendCanvasHeight: number = 200

  private categoryContextSettings: RenderingContextSettings = new RenderingContextSettings(true)
  private categoryContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.categoryContextSettings)
  private trendContextSettings: RenderingContextSettings = new RenderingContextSettings(true)
  private trendContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.trendContextSettings)

  @State totalIncome: number = 0
  @State totalExpenditure: number = 0
  @State balance: number = 0
  @State hasCurrentMonthBills: boolean = false
  @State categoryStats: CategoryStat[] = []
  @State weeklyTrends: WeeklyTrend[] = []
  @State selectedWeekIndex: number = 0
  @State selectedWeekText: string = '第1周：收入 ￥0.00，支出 ￥0.00'
  @Prop @Watch('handleRefreshSignalChange') refreshSignal: number = 0
  private hasRegisteredSyncEvent: boolean = false
  private isReportVisible: boolean = false

  private isDataReady(): boolean {
    return !!InitDatabase.contactDataRdbStore && !!BillController.transactionController
  }

  private formatMoney(value: number): string {
    return `￥${value.toFixed(2)}`
  }

  private getIncomePercent(): number {
    const total = this.totalIncome + this.totalExpenditure
    return total > 0 ? (this.totalIncome / total) * 100 : 0
  }

  private getExpenditurePercent(): number {
    const total = this.totalIncome + this.totalExpenditure
    return total > 0 ? (this.totalExpenditure / total) * 100 : 0
  }

  private getRatioAnalysis(): string {
    if (!this.hasCurrentMonthBills) {
      return '暂无本月账单数据，记一笔后即可生成分析。'
    }
    if (this.balance > 0) {
      return '本月收入高于支出，结余情况良好。'
    }
    if (this.balance === 0) {
      return '本月收支基本持平，建议继续保持记录习惯。'
    }
    return '本月支出占比较高，建议适当控制消费。'
  }

  private getCategorySummaryText(item: CategoryStat): string {
    return `${item.name}：${this.formatMoney(item.amount)}，占比 ${item.percent.toFixed(0)}%`
  }

  private updateSelectedWeek(index: number): void {
    if (this.weeklyTrends.length === 0) {
      this.selectedWeekText = '暂无收支趋势数据'
      return
    }
    const safeIndex = Math.min(Math.max(index, 0), this.weeklyTrends.length - 1)
    this.selectedWeekIndex = safeIndex
    const item = this.weeklyTrends[safeIndex]
    this.selectedWeekText = `${item.label}：收入 ${this.formatMoney(item.income)}，支出 ${this.formatMoney(item.expenditure)}`
  }

  private buildCategoryStats(expenditureList: Transaction[]): CategoryStat[] {
    const categoryTotals: Record<number, number> = {}
    expenditureList.forEach((item: Transaction) => {
      categoryTotals[item.category] = (categoryTotals[item.category] || 0) + item.amount
    })

    const total = expenditureList.reduce((sum: number, item: Transaction) => sum + item.amount, 0)
    const items: CategoryStat[] = Object.keys(categoryTotals)
      .map((key: string) => {
        const code = Number(key)
        const amount = categoryTotals[code]
        return {
          name: categoryMap[code] || '其他',
          amount: amount,
          percent: total > 0 ? (amount / total) * 100 : 0
        } as CategoryStat
      })
      .sort((a: CategoryStat, b: CategoryStat) => b.amount - a.amount)

    if (items.length <= 5) {
      return items
    }

    const topItems = items.slice(0, 4)
    const otherAmount = items.slice(4).reduce((sum: number, item: CategoryStat) => sum + item.amount, 0)
    topItems.push({
      name: '其他',
      amount: otherAmount,
      percent: total > 0 ? (otherAmount / total) * 100 : 0
    })
    return topItems
  }

  private buildWeeklyTrends(incomeList: Transaction[], expenditureList: Transaction[]): WeeklyTrend[] {
    const weeks = getWeekRangesOfMonth(new Date())
    return weeks.map((range: WeekRange, index: number) => {
      const income = incomeList
        .filter((item: Transaction) => item.date >= range.start.getTime() && item.date <= range.end.getTime())
        .reduce((sum: number, item: Transaction) => sum + item.amount, 0)
      const expenditure = expenditureList
        .filter((item: Transaction) => item.date >= range.start.getTime() && item.date <= range.end.getTime())
        .reduce((sum: number, item: Transaction) => sum + item.amount, 0)
      return {
        label: `第${index + 1}周`,
        income: income,
        expenditure: expenditure
      } as WeeklyTrend
    })
  }

  private drawCategoryChart(): void {
    const ctx = this.categoryContext
    const width = this.categoryCanvasWidth
    const height = this.categoryCanvasHeight
    ctx.clearRect(0, 0, width, height)
    if (this.categoryStats.length === 0) {
      return
    }

    const labelWidth = 64
    const barStartX = 74
    const barMaxWidth = width - barStartX - 64
    const rowHeight = 34
    const top = 12
    const maxAmount = Math.max(...this.categoryStats.map((item: CategoryStat) => item.amount), 1)

    ctx.font = '14px sans-serif'
    ctx.textBaseline = 'middle'
    this.categoryStats.forEach((item: CategoryStat, index: number) => {
      const y = top + index * rowHeight + 12
      const barWidth = (item.amount / maxAmount) * barMaxWidth
      ctx.fillStyle = '#4d6f62'
      ctx.textAlign = 'left'
      ctx.fillText(item.name, 0, y)
      ctx.fillStyle = '#eef6f1'
      ctx.fillRect(barStartX, y - 8, barMaxWidth, 16)
      ctx.fillStyle = '#44d080'
      ctx.fillRect(barStartX, y - 8, barWidth, 16)
      ctx.fillStyle = '#59636e'
      ctx.textAlign = 'right'
      ctx.fillText(`${item.percent.toFixed(0)}%`, width - 4, y)
    })
  }

  private drawTrendChart(): void {
    const ctx = this.trendContext
    const width = this.trendCanvasWidth
    const height = this.trendCanvasHeight
    const paddingLeft = 38
    const paddingRight = 14
    const paddingTop = 18
    const paddingBottom = 38
    const chartW = width - paddingLeft - paddingRight
    const chartH = height - paddingTop - paddingBottom
    ctx.clearRect(0, 0, width, height)
    if (this.weeklyTrends.length === 0) {
      return
    }

    const maxVal = Math.max(
      ...this.weeklyTrends.map((item: WeeklyTrend) => Math.max(item.income, item.expenditure)),
      1
    )
    ctx.strokeStyle = '#dfe6e2'
    ctx.lineWidth = 1
    ctx.beginPath()
    ctx.moveTo(paddingLeft, paddingTop)
    ctx.lineTo(paddingLeft, paddingTop + chartH)
    ctx.lineTo(paddingLeft + chartW, paddingTop + chartH)
    ctx.stroke()

    const groupWidth = chartW / this.weeklyTrends.length
    const barWidth = Math.min(18, groupWidth / 4)
    ctx.font = '12px sans-serif'
    ctx.textAlign = 'center'
    ctx.textBaseline = 'middle'

    this.weeklyTrends.forEach((item: WeeklyTrend, index: number) => {
      const centerX = paddingLeft + groupWidth * index + groupWidth / 2
      const baseY = paddingTop + chartH
      const incomeHeight = (item.income / maxVal) * chartH
      const expenditureHeight = (item.expenditure / maxVal) * chartH
      const incomeX = centerX - barWidth - 3
      const expenditureX = centerX + 3

      if (index === this.selectedWeekIndex) {
        ctx.fillStyle = 'rgba(78, 205, 196, 0.12)'
        ctx.fillRect(centerX - groupWidth / 2 + 3, paddingTop, groupWidth - 6, chartH)
      }

      ctx.fillStyle = '#2ecc71'
      ctx.fillRect(incomeX, baseY - incomeHeight, barWidth, incomeHeight)
      ctx.fillStyle = '#ff6b6b'
      ctx.fillRect(expenditureX, baseY - expenditureHeight, barWidth, expenditureHeight)
      ctx.fillStyle = '#63716b'
      ctx.fillText(item.label.replace('第', '').replace('周', '周'), centerX, baseY + 18)
    })

    ctx.fillStyle = '#2ecc71'
    ctx.fillRect(width - 92, 8, 10, 10)
    ctx.fillStyle = '#63716b'
    ctx.textAlign = 'left'
    ctx.fillText('收入', width - 78, 13)
    ctx.fillStyle = '#ff6b6b'
    ctx.fillRect(width - 42, 8, 10, 10)
    ctx.fillStyle = '#63716b'
    ctx.fillText('支出', width - 28, 13)
  }

  private handleTrendTap(point: ChartTapPoint): void {
    if (this.weeklyTrends.length === 0) {
      return
    }
    const paddingLeft = 38
    const paddingRight = 14
    const chartW = this.trendCanvasWidth - paddingLeft - paddingRight
    const groupWidth = chartW / this.weeklyTrends.length
    const rawIndex = Math.floor((point.x - paddingLeft) / groupWidth)
    this.updateSelectedWeek(rawIndex)
    this.drawTrendChart()
  }

  private refreshReportData(): void {
    if (!this.isDataReady()) {
      return
    }

    const now = new Date()
    const monthStartTime = new Date(now.getFullYear(), now.getMonth(), 1, 0, 0, 0, 0)
    const monthEndTime = new Date(now.getFullYear(), now.getMonth() + 1, 0, 23, 59, 59, 999)
    const incomeResult = BillController.transactionController.searchBills(
      0,
      undefined,
      monthStartTime.getTime(),
      monthEndTime.getTime()
    )
    const expenditureResult = BillController.transactionController.searchBills(
      1,
      undefined,
      monthStartTime.getTime(),
      monthEndTime.getTime()
    )

    const incomeList = incomeResult.success ? incomeResult.data as Transaction[] : []
    const expenditureList = expenditureResult.success ? expenditureResult.data as Transaction[] : []
    this.totalIncome = incomeList.reduce((sum: number, item: Transaction) => sum + item.amount, 0)
    this.totalExpenditure = expenditureList.reduce((sum: number, item: Transaction) => sum + item.amount, 0)
    this.balance = this.totalIncome - this.totalExpenditure
    this.hasCurrentMonthBills = incomeList.length > 0 || expenditureList.length > 0
    this.categoryStats = this.buildCategoryStats(expenditureList)
    this.weeklyTrends = this.buildWeeklyTrends(incomeList, expenditureList)
    this.updateSelectedWeek(this.selectedWeekIndex)
    this.drawCategoryChart()
    this.drawTrendChart()

    if (!incomeResult.success || !expenditureResult.success) {
      promptAction.openToast({
        message: '查询本月统计数据失败',
        duration: 2000
      }).catch(() => {
        console.error('MyForm: toast failed')
      })
    }
  }

  private handleRefreshSignalChange(): void {
    this.refreshReportData()
  }

  private handleVisibleAreaChange(isVisible: boolean): void {
    if (isVisible && !this.isReportVisible) {
      this.refreshReportData()
    }
    this.isReportVisible = isVisible
  }

  aboutToAppear(): void {
    if (!this.hasRegisteredSyncEvent) {
      const innerEvent: emitter.InnerEvent = {
        eventId: 4
      }
      emitter.on(innerEvent, () => {
        this.refreshReportData()
      })
      this.hasRegisteredSyncEvent = true
    }
    this.refreshReportData()
  }

  @Builder
  private headerBuilder() {
    Row() {
      Text('生活数据统计报告')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor('#1f1f1f')
    }
    .padding({ left: 20, right: 20, top: 10, bottom: 10 })
    .width('100%')
    .height(70)
    .backgroundColor(Color.White)
    .shadow({ radius: 8, color: 'rgba(0, 0, 0, 0.1)', offsetY: 4 })
  }

  @Builder
  private cardTitle(icon: Resource, title: string, color: string = '#44d080') {
    Row({ space: 8 }) {
      SymbolGlyph(icon)
        .fontSize(21)
        .fontColor([color])
      Text(title)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#1f1f1f')
    }
    .width('100%')
  }

  @Builder
  private emptyState(title: string, desc?: string) {
    Column({ space: 6 }) {
      Text(title)
        .fontSize(14)
        .fontColor('#7e8b86')
      if (desc) {
        Text(desc)
          .fontSize(12)
          .fontColor('#9aa6a1')
      }
    }
    .width('100%')
    .height(96)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor('#f6fbf8')
    .borderRadius(12)
  }

  @Builder
  private overviewItem(title: string, amount: string, color: string) {
    Column({ space: 8 }) {
      Text(title)
        .fontSize(13)
        .fontColor('#6d7680')
      Text(amount)
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
    }
    .layoutWeight(1)
    .height(76)
    .padding(10)
    .backgroundColor('#f7fbf9')
    .borderRadius(10)
    .alignItems(HorizontalAlign.Center)
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  private overviewCard() {
    Column({ space: 14 }) {
      this.cardTitle($r('sys.symbol.building'), '收支概览')
      if (!this.hasCurrentMonthBills) {
        this.emptyState('暂无本月账单数据', '记一笔账单后即可生成统计报告')
      } else {
        Row({ space: 10 }) {
          this.overviewItem('本月收入', this.formatMoney(this.totalIncome), '#2ecc71')
          this.overviewItem('本月支出', this.formatMoney(this.totalExpenditure), '#ff6b6b')
          this.overviewItem('本月结余', this.formatMoney(this.balance), this.balance >= 0 ? '#176b4d' : '#ff6b6b')
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ radius: 12, color: 'rgba(0, 0, 0, 0.08)', offsetY: 5 })
  }

  @Builder
  private categoryCard() {
    Column({ space: 12 }) {
      this.cardTitle($r('sys.symbol.Investment_stable_value_add'), '支出分类分析', '#4ecdc4')
      if (this.categoryStats.length === 0) {
        this.emptyState('暂无支出分类数据')
      } else {
        Canvas(this.categoryContext)
          .width(this.categoryCanvasWidth)
          .height(this.categoryCanvasHeight)
          .onReady(() => {
            this.drawCategoryChart()
          })
        Column({ space: 6 }) {
          ForEach(this.categoryStats, (item: CategoryStat) => {
            Row() {
              Text(this.getCategorySummaryText(item))
                .fontSize(13)
                .fontColor('#4f5d57')
            }
            .width('100%')
          }, (item: CategoryStat) => item.name)
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ radius: 12, color: 'rgba(0, 0, 0, 0.08)', offsetY: 5 })
  }

  @Builder
  private trendCard() {
    Column({ space: 12 }) {
      this.cardTitle($r('sys.symbol.Investment_stable_value_add'), '本月收支趋势', '#44d080')
      if (!this.hasCurrentMonthBills) {
        this.emptyState('暂无收支趋势数据')
      } else {
        Canvas(this.trendContext)
          .width(this.trendCanvasWidth)
          .height(this.trendCanvasHeight)
          .onReady(() => {
            this.drawTrendChart()
          })
          .onTouch((event: TouchEvent) => {
            if (event.type !== TouchType.Down || event.touches.length === 0) {
              return
            }
            const touchPoint: ChartTapPoint = { x: event.touches[0].x, y: event.touches[0].y }
            this.handleTrendTap(touchPoint)
          })
        Text(this.selectedWeekText)
          .fontSize(14)
          .fontColor('#36584b')
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor('#f2faf6')
          .borderRadius(10)
          .width('100%')
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ radius: 12, color: 'rgba(0, 0, 0, 0.08)', offsetY: 5 })
  }

  @Builder
  private progressLine(label: string, amount: string, percent: number, color: string) {
    Column({ space: 7 }) {
      Row() {
        Text(label)
          .fontSize(14)
          .fontColor('#4d5a54')
          .fontWeight(FontWeight.Medium)
        Text(`${amount} · ${percent.toFixed(2)}%`)
          .fontSize(13)
          .fontColor('#66726d')
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(10)
          .backgroundColor('#edf2ef')
          .borderRadius(5)
        Row()
          .width(`${percent.toFixed(2)}%`)
          .height(10)
          .backgroundColor(color)
          .borderRadius(5)
      }
      .width('100%')
      .height(10)
    }
    .width('100%')
  }

  @Builder
  private ratioCard() {
    Column({ space: 14 }) {
      this.cardTitle($r('sys.symbol.percent_coupon'), '收支比例')
      this.progressLine('本月收入', this.formatMoney(this.totalIncome), this.getIncomePercent(), '#2ecc71')
      this.progressLine('本月支出', this.formatMoney(this.totalExpenditure), this.getExpenditurePercent(), '#ff6b6b')
      Text(this.getRatioAnalysis())
        .fontSize(13)
        .fontColor('#4d6f62')
        .padding({ left: 12, right: 12, top: 9, bottom: 9 })
        .backgroundColor('#f4fbf7')
        .borderRadius(10)
        .width('100%')
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ radius: 12, color: 'rgba(0, 0, 0, 0.08)', offsetY: 5 })
  }

  build() {
    Column() {
      this.headerBuilder()
      List({ space: 12 }) {
        ListItem() {
          this.overviewCard()
        }
        ListItem() {
          this.categoryCard()
        }
        ListItem() {
          this.trendCard()
        }
        ListItem() {
          this.ratioCard()
        }
      }
      .width('100%')
      .layoutWeight(1)
      .padding(10)
      .scrollBar(BarState.Off)
      .backgroundColor('#f5f5f5')
    }
    .width('100%')
    .height('100%')
    .onVisibleAreaChange([0.0, 1.0], (isVisible: boolean) => {
      this.handleVisibleAreaChange(isVisible)
    })
  }
}
