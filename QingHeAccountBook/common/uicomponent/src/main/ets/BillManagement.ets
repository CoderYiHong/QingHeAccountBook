import {
  accountCategory,
  BillController,
  categoryMap,
  expenditureCategoryCodes,
  iconMap,
  incomeCategoryCodes,
  Transaction
} from 'billfeature'
import { promptAction } from '@kit.ArkUI'
import { emitter } from '@kit.BasicServicesKit'
import { InitDatabase } from 'utils'

interface CategoryEntry {
  code: number
  name: string
}

interface BillDateGroup {
  dateKey: string
  dateTitle: string
  bills: Transaction[]
}

@Builder
export function BillManagementBuilder(value: object) {
  NavDestination() {
    BillManagement()
  }
  .hideTitleBar(true)
}

@Component
export struct BillManagement {
  @Consume('billPathStack') billPathStack: NavPathStack

  @State loading: boolean = true
  @State allBills: Transaction[] = []
  @State listData: Transaction[] = []
  @State groupedBills: BillDateGroup[] = []

  @State selectedType: number = -1 // -1:全部, 0:收入, 1:支出
  @State selectedCategory: number = -1
  @State selectedDateRange: number = 2 // 0:全部, 1:近7天, 2:本月
  @State keyword: string = ''
  @State minAmountText: string = ''
  @State maxAmountText: string = ''
  @State swipedBillId: number = -1

  @State totalIncome: number = 0
  @State totalExpenditure: number = 0

  @State showEditPanel: boolean = false
  @State editId: number = -1
  @State editType: number = 1
  @State editTitle: string = ''
  @State editAmountText: string = ''
  @State editCategory: number = 4
  @State editAccount: number = 0
  @State editNote: string = ''
  @State editDate: number = 0
  @State editCategoryValue: ResourceStr = ''
  @State editAccountValue: ResourceStr = ''
  @State showDeleteDialog: boolean = false
  @State deleteId: number = -1
  @State deleteTitle: string = ''
  @State deleteAmountText: string = ''
  private hasRegisteredSyncEvent: boolean = false

  private isDataReady(): boolean {
    return !!InitDatabase.contactDataRdbStore && !!BillController.transactionController
  }

  aboutToAppear(): void {
    this.loadBills()
    if (!this.hasRegisteredSyncEvent) {
      const innerEvent: emitter.InnerEvent = {
        eventId: 4
      }
      emitter.on(innerEvent, () => {
        this.loadBills()
      })
      this.hasRegisteredSyncEvent = true
    }
  }

  private loadBills(): void {
    if (!this.isDataReady()) {
      this.loading = false
      return
    }
    this.loading = true
    const res = BillController.transactionController.getBillList()
    if (res.success) {
      this.allBills = (res.data as Transaction[]) || []
      this.applyFilters()
    } else {
      this.allBills = []
      this.listData = []
      this.groupedBills = []
      promptAction.openToast({
        message: '加载账单失败',
        duration: 2000
      }).catch(() => {
        console.error('userInfo: 弹窗错误, 标识: bm1')
      })
    }
    this.loading = false
  }

  private emitBillChanged(): void {
    const innerEvent: emitter.InnerEvent = {
      eventId: 4
    }
    emitter.emit(innerEvent)
  }

  private getCategoryEntriesByType(type: number): CategoryEntry[] {
    const keys: number[] = Object.keys(categoryMap).map((item: string) => Number(item))
    let result: CategoryEntry[] = []
    keys.forEach((code: number) => {
      const isIncome = incomeCategoryCodes.includes(code)
      const isExpenditure = expenditureCategoryCodes.includes(code)
      if (type === 0 && isIncome) {
        const entry: CategoryEntry = { code: code, name: categoryMap[code] }
        result.push(entry)
      } else if (type === 1 && isExpenditure) {
        const entry: CategoryEntry = { code: code, name: categoryMap[code] }
        result.push(entry)
      } else if (type === -1) {
        const entry: CategoryEntry = { code: code, name: categoryMap[code] }
        result.push(entry)
      }
    })
    return result
  }

  private getDateText(time: number): string {
    const date = new Date(time)
    const month = date.getMonth() + 1
    const day = date.getDate()
    const hour = date.getHours()
    const minute = date.getMinutes().toString().padStart(2, '0')
    return `${month}月${day}日 ${hour}:${minute}`
  }

  private getDateKey(time: number): string {
    const date = new Date(time)
    const month = (date.getMonth() + 1).toString().padStart(2, '0')
    const day = date.getDate().toString().padStart(2, '0')
    return `${date.getFullYear()}-${month}-${day}`
  }

  private getGroupTitle(time: number): string {
    const date = new Date(time)
    const weekNames: string[] = ['周日', '周一', '周二', '周三', '周四', '周五', '周六']
    return `${date.getFullYear()}年${date.getMonth() + 1}月${date.getDate()}日 ${weekNames[date.getDay()]}`
  }

  private buildDateGroups(list: Transaction[]): BillDateGroup[] {
    const groups: BillDateGroup[] = []
    list.forEach((item: Transaction) => {
      const key = this.getDateKey(item.date)
      const index = groups.findIndex((group: BillDateGroup) => group.dateKey === key)
      if (index >= 0) {
        groups[index].bills.push(item)
      } else {
        groups.push({
          dateKey: key,
          dateTitle: this.getGroupTitle(item.date),
          bills: [item]
        })
      }
    })
    return groups
  }

  // type 统一为 0=收入，1=支出；旧数据按当前 type 兜底展示。
  private isIncomeBill(item: Transaction): boolean {
    return item.type === 0
  }

  private isTypeMatched(item: Transaction): boolean {
    if (this.selectedType === -1) {
      return true
    }
    const isIncome = this.isIncomeBill(item)
    if (this.selectedType === 0) {
      return isIncome
    }
    return !isIncome
  }

  private isWithinDateRange(time: number): boolean {
    const date = new Date(time)
    if (this.selectedDateRange === 0) {
      return true
    }
    if (this.selectedDateRange === 1) {
      const start = new Date()
      start.setDate(start.getDate() - 6)
      start.setHours(0, 0, 0, 0)
      return date.getTime() >= start.getTime()
    }
    const now = new Date()
    const monthStart = new Date(now.getFullYear(), now.getMonth(), 1)
    monthStart.setHours(0, 0, 0, 0)
    return date.getTime() >= monthStart.getTime()
  }

  private applyFilters(): void {
    const keywordLower = this.keyword.trim().toLowerCase()
    const minAmount = this.minAmountText.trim().length > 0 ? Number(this.minAmountText) : undefined
    const maxAmount = this.maxAmountText.trim().length > 0 ? Number(this.maxAmountText) : undefined
    const result: Transaction[] = this.allBills.filter((item: Transaction) => {
      if (!this.isTypeMatched(item)) {
        return false
      }
      if (this.selectedCategory !== -1 && item.category !== this.selectedCategory) {
        return false
      }
      if (!this.isWithinDateRange(item.date)) {
        return false
      }
      if (minAmount !== undefined && Number.isFinite(minAmount) && item.amount < minAmount) {
        return false
      }
      if (maxAmount !== undefined && Number.isFinite(maxAmount) && item.amount > maxAmount) {
        return false
      }
      if (keywordLower.length > 0) {
        const title = item.title ? item.title.toLowerCase() : ''
        const note = item.note ? item.note.toLowerCase() : ''
        return title.includes(keywordLower) || note.includes(keywordLower)
      }
      return true
    })

    result.sort((a: Transaction, b: Transaction) => b.date - a.date)
    this.listData = [...result]
    this.groupedBills = this.buildDateGroups(result)
    this.totalIncome = result.reduce((sum: number, item: Transaction) => this.isIncomeBill(item) ? sum + item.amount : sum, 0)
    this.totalExpenditure = result.reduce((sum: number, item: Transaction) => this.isIncomeBill(item) ? sum : sum + item.amount, 0)
  }

  private changeType(type: number): void {
    this.selectedType = type
    this.selectedCategory = -1
    this.applyFilters()
  }

  private changeCategory(category: number): void {
    this.selectedCategory = category
    this.applyFilters()
  }

  private changeDateRange(range: number): void {
    this.selectedDateRange = range
    this.applyFilters()
  }

  private resetFilters(): void {
    this.selectedType = -1
    this.selectedCategory = -1
    this.selectedDateRange = 0
    this.keyword = ''
    this.minAmountText = ''
    this.maxAmountText = ''
    this.swipedBillId = -1
    this.applyFilters()
  }

  private requestDelete(item: Transaction): void {
    this.deleteId = item.id || -1
    this.deleteTitle = item.title
    this.deleteAmountText = `${this.isIncomeBill(item) ? '+' : '-'}￥${item.amount.toFixed(2)}`
    this.showDeleteDialog = true
  }

  private deleteBill(id: number): void {
    const res = BillController.transactionController.deleteBill(id)
    if (res.success) {
      promptAction.openToast({
        message: '删除成功',
        duration: 1500
      }).catch(() => {
        console.error('userInfo: 弹窗错误, 标识: bm2')
      })
      this.emitBillChanged()
      this.loadBills()
      this.swipedBillId = -1
    } else {
      promptAction.openToast({
        message: '删除失败，请重试',
        duration: 2000
      }).catch(() => {
        console.error('userInfo: 弹窗错误, 标识: bm3')
      })
    }
  }

  private confirmDelete(): void {
    if (this.deleteId <= 0) {
      this.showDeleteDialog = false
      return
    }
    const targetId = this.deleteId
    this.showDeleteDialog = false
    if (this.showEditPanel && this.editId === targetId) {
      this.showEditPanel = false
    }
    this.deleteBill(targetId)
  }

  private openEditPanel(item: Transaction): void {
    this.editId = item.id || -1
    this.editType = item.type
    this.editTitle = item.title
    this.editAmountText = item.amount.toString()
    this.editCategory = item.category
    this.editAccount = item.accountCategory
    this.editNote = item.note || ''
    this.editDate = item.date
    this.editCategoryValue = categoryMap[this.editCategory]
    this.editAccountValue = accountCategory[this.editAccount].name
    this.showEditPanel = true
  }

  private categorySelectOptions(): SelectOption[] {
    const entries = this.getCategoryEntriesByType(this.editType)
    return entries.map((item: CategoryEntry) => {
      const option: SelectOption = { value: item.name }
      return option
    })
  }

  private getEditCategoryIndex(): number {
    const entries = this.getCategoryEntriesByType(this.editType)
    const index = entries.findIndex((item: CategoryEntry) => item.code === this.editCategory)
    return index >= 0 ? index : 0
  }

  private accountSelectOptions(): SelectOption[] {
    const entries: Array<SelectOption> = []
    Object.keys(accountCategory).forEach((key: string) => {
      const code = Number(key)
      const option: SelectOption = { value: accountCategory[code].name }
      entries.push(option)
    })
    return entries
  }

  private saveEdit(): void {
    const amount = Number(this.editAmountText)
    if (this.editTitle.trim().length === 0) {
      promptAction.openToast({
        message: '标题不能为空',
        duration: 1500
      }).catch(() => {
        console.error('userInfo: 弹窗错误, 标识: bm4')
      })
      return
    }
    if (!Number.isFinite(amount) || amount <= 0) {
      promptAction.openToast({
        message: '金额必须大于0',
        duration: 1500
      }).catch(() => {
        console.error('userInfo: 弹窗错误, 标识: bm5')
      })
      return
    }
    const updated = new Transaction(
      this.editType,
      amount,
      this.editCategory,
      this.editAccount,
      this.editDate,
      this.editTitle.trim(),
      this.editNote
    )
    updated.id = this.editId

    const res = BillController.transactionController.updateBill(updated)
    if (res.success) {
      this.showEditPanel = false
      promptAction.openToast({
        message: '修改成功',
        duration: 1500
      }).catch(() => {
        console.error('userInfo: 弹窗错误, 标识: bm6')
      })
      this.emitBillChanged()
      this.loadBills()
    } else {
      promptAction.openToast({
        message: '修改失败，请检查输入',
        duration: 2000
      }).catch(() => {
        console.error('userInfo: 弹窗错误, 标识: bm7')
      })
    }
  }

  // group: 0=类型, 1=分类, 2=时间
  private isChipSelected(group: number, value: number): boolean {
    if (group === 0) {
      return this.selectedType === value
    }
    if (group === 1) {
      return this.selectedCategory === value
    }
    return this.selectedDateRange === value
  }

  @Builder
  private baseChip(text: string, group: number, value: number, onClick: () => void) {
    Row() {
      Text(text)
        .fontSize(13)
        .fontWeight(this.isChipSelected(group, value) ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.isChipSelected(group, value) ? Color.White : '#59636e')
    }
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .backgroundColor(this.isChipSelected(group, value) ? '#4ecdc4' : '#eef2f5')
      .borderRadius(16)
      .constraintSize({ minHeight: 30 })
      .onClick(() => {
        onClick()
      })
  }

  @Builder
  private topHeader() {
    Row() {
      Row({ space: 10 }) {
        SymbolGlyph($r('sys.symbol.chevron_backward'))
          .fontSize(20)
          .fontColor(['#1f1f1f'])
          .onClick(() => {
            this.billPathStack.pop()
          })
        Text('账单管理')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
      }
      SymbolGlyph($r('sys.symbol.arrow_clockwise'))
        .fontSize(20)
        .fontColor(['#4ecdc4'])
        .onClick(() => {
          this.loadBills()
        })
    }
    .justifyContent(FlexAlign.SpaceBetween)
    .alignItems(VerticalAlign.Center)
    .padding({ left: 16, right: 16, top: 14, bottom: 12 })
    .width('100%')
    .backgroundColor(Color.White)
    .shadow({ radius: 8, color: 'rgba(0,0,0,0.08)', offsetY: 2 })
  }

  @Builder
  private summaryCard() {
    Column({ space: 12 }) {
      Row() {
        Text('筛选结果汇总')
          .fontSize(15)
          .fontColor('#6d7680')
        Text(`共${this.listData.length}条`)
          .fontSize(13)
          .fontColor('#8b949e')
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)

      Row({ space: 10 }) {
        Column({ space: 6 }) {
          Text('收入')
            .fontSize(13)
            .fontColor('#6d7680')
          Text(`￥${this.totalIncome.toFixed(2)}`)
            .fontSize(18)
            .fontColor('#2ecc71')
            .fontWeight(FontWeight.Bold)
        }
        .layoutWeight(1)
        .padding(12)
        .backgroundColor('#f4fbf7')
        .borderRadius(10)
        .alignItems(HorizontalAlign.Start)

        Column({ space: 6 }) {
          Text('支出')
            .fontSize(13)
            .fontColor('#6d7680')
          Text(`￥${this.totalExpenditure.toFixed(2)}`)
            .fontSize(18)
            .fontColor('#ff6b6b')
            .fontWeight(FontWeight.Bold)
        }
        .layoutWeight(1)
        .padding(12)
        .backgroundColor('#fff5f5')
        .borderRadius(10)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .backgroundColor(Color.White)
    .borderRadius(16)
  }

  @Builder
  private filterPanel() {
    Column({ space: 10 }) {
      TextInput({ placeholder: '搜索标题/备注关键字', text: this.keyword })
        .width('100%')
        .height(42)
        .fontSize(14)
        .backgroundColor('#f2f5f7')
        .borderRadius(10)
        .onChange((val: string) => {
          this.keyword = val
          this.applyFilters()
        })

      Row({ space: 8 }) {
        this.baseChip('全部类型', 0, -1, () => this.changeType(-1))
        this.baseChip('收入', 0, 0, () => this.changeType(0))
        this.baseChip('支出', 0, 1, () => this.changeType(1))
      }
      .width('100%')

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
        this.baseChip('全部分类', 1, -1, () => this.changeCategory(-1))
        ForEach(this.getCategoryEntriesByType(this.selectedType), (item: CategoryEntry) => {
          this.baseChip(item.name, 1, item.code, () => this.changeCategory(item.code))
        })
      }
      .padding({ top: 2 })
      .width('100%')

      Row({ space: 8 }) {
        this.baseChip('全部时间', 2, 0, () => this.changeDateRange(0))
        this.baseChip('近7天', 2, 1, () => this.changeDateRange(1))
        this.baseChip('本月', 2, 2, () => this.changeDateRange(2))
      }
      .width('100%')

      Row({ space: 8 }) {
        TextInput({ placeholder: '最低金额', text: this.minAmountText })
          .layoutWeight(1)
          .height(40)
          .type(InputType.Number)
          .fontSize(13)
          .backgroundColor('#f2f5f7')
          .borderRadius(10)
          .onChange((val: string) => {
            this.minAmountText = val
            this.applyFilters()
          })
        TextInput({ placeholder: '最高金额', text: this.maxAmountText })
          .layoutWeight(1)
          .height(40)
          .type(InputType.Number)
          .fontSize(13)
          .backgroundColor('#f2f5f7')
          .borderRadius(10)
          .onChange((val: string) => {
            this.maxAmountText = val
            this.applyFilters()
          })
      }
      .width('100%')

      Button('重置筛选')
        .height(36)
        .width('100%')
        .fontSize(14)
        .fontColor('#4ecdc4')
        .backgroundColor('#edf9f7')
        .borderRadius(10)
        .onClick(() => {
          this.resetFilters()
        })
    }
    .width('100%')
    .padding(14)
    .backgroundColor(Color.White)
    .borderRadius(16)
  }

  @Builder
  private billItem(item: Transaction) {
    Stack({ alignContent: Alignment.End }) {
      Button('删除')
        .width(78)
        .height('100%')
        .fontColor(Color.White)
        .backgroundColor('#ff6b6b')
        .borderRadius(14)
        .onClick(() => {
          this.requestDelete(item)
        })

      Column({ space: 8 }) {
        Row() {
          Row({ space: 10 }) {
            SymbolGlyph(iconMap[item.category])
              .padding(9)
              .backgroundColor('#f1f4f6')
              .fontSize(19)
              .borderRadius(20)
              .fontColor([this.isIncomeBill(item) ? '#2ecc71' : '#ff6b6b'])
            Column({ space: 4 }) {
              Text(item.title)
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .fontColor('#1f1f1f')
              Text(`${categoryMap[item.category]} · ${accountCategory[item.accountCategory].name}`)
                .fontSize(12)
                .fontColor('#8a939d')
              Text(this.getDateText(item.date))
                .fontSize(12)
                .fontColor('#8a939d')
            }
            .alignItems(HorizontalAlign.Start)
          }
          .layoutWeight(1)

          Column({ space: 8 }) {
            Text(this.isIncomeBill(item) ? `+￥${item.amount.toFixed(2)}` : `-￥${item.amount.toFixed(2)}`)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.isIncomeBill(item) ? '#2ecc71' : '#ff6b6b')
            Row({ space: 14 }) {
              SymbolGlyph($r('sys.symbol.square_and_pencil'))
                .fontSize(16)
                .fontColor(['#4ecdc4'])
                .onClick(() => this.openEditPanel(item))
              SymbolGlyph($r('sys.symbol.trash'))
                .fontSize(16)
                .fontColor(['#ff6b6b'])
                .onClick(() => {
                  this.requestDelete(item)
                })
            }
          }
          .alignItems(HorizontalAlign.End)
        }
        .width('100%')

        if (item.note && item.note.trim().length > 0) {
          Text(`备注：${item.note}`)
            .fontSize(12)
            .fontColor('#7f8791')
            .width('100%')
        }
      }
      .width('100%')
      .padding(12)
      .backgroundColor(Color.White)
      .borderRadius(14)
      .offset({ x: this.swipedBillId === (item.id || -1) ? -86 : 0 })
      .animation({ duration: 160, curve: Curve.EaseOut })
      .gesture(
        PanGesture(new PanGestureOptions({
          fingers: 1,
          direction: PanDirection.Horizontal
        }))
          .onActionEnd((event: GestureEvent) => {
            if (event.offsetX < -36) {
              this.swipedBillId = item.id || -1
            } else if (event.offsetX > 20) {
              this.swipedBillId = -1
            }
          })
      )
    }
    .width('100%')
    .height(item.note && item.note.trim().length > 0 ? 98 : 74)
  }

  @Builder
  private editPanel() {
    if (this.showEditPanel) {
      Stack() {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(Color.Black)
          .opacity(0.35)
          .onClick(() => {
            this.showEditPanel = false
          })

        Column({ space: 14 }) {
          Row() {
            Text('编辑账单')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
            SymbolGlyph($r('sys.symbol.xmark'))
              .fontSize(18)
              .onClick(() => {
                this.showEditPanel = false
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.SpaceBetween)

          Row({ space: 10 }) {
            Button('收入')
              .layoutWeight(1)
              .height(38)
              .fontColor(this.editType === 0 ? Color.White : '#4ecdc4')
              .backgroundColor(this.editType === 0 ? '#4ecdc4' : '#edf9f7')
              .borderRadius(8)
              .onClick(() => {
                this.editType = 0
                this.editCategory = 1
                this.editCategoryValue = categoryMap[this.editCategory]
              })
            Button('支出')
              .layoutWeight(1)
              .height(38)
              .fontColor(this.editType === 1 ? Color.White : '#4ecdc4')
              .backgroundColor(this.editType === 1 ? '#4ecdc4' : '#edf9f7')
              .borderRadius(8)
              .onClick(() => {
                this.editType = 1
                this.editCategory = 4
                this.editCategoryValue = categoryMap[this.editCategory]
              })
          }
          .width('100%')

          TextInput({ text: this.editTitle, placeholder: '账单标题' })
            .height(42)
            .backgroundColor('#f2f5f7')
            .borderRadius(10)
            .onChange((val: string) => {
              this.editTitle = val
            })

          TextInput({ text: this.editAmountText, placeholder: '金额' })
            .height(42)
            .type(InputType.Number)
            .backgroundColor('#f2f5f7')
            .borderRadius(10)
            .onChange((val: string) => {
              this.editAmountText = val
            })

          Row({ space: 10 }) {
            Select(this.categorySelectOptions())
              .layoutWeight(1)
              .height(42)
              .value(this.editCategoryValue)
              .selected(this.getEditCategoryIndex())
              .onSelect((index: number) => {
                const entries = this.getCategoryEntriesByType(this.editType)
                if (index >= 0 && index < entries.length) {
                  this.editCategory = entries[index].code
                  this.editCategoryValue = entries[index].name
                }
              })

            Select(this.accountSelectOptions())
              .layoutWeight(1)
              .height(42)
              .value(this.editAccountValue)
              .selected(this.editAccount)
              .onSelect((index: number, value: string) => {
                this.editAccount = index
                this.editAccountValue = value
              })
          }
          .width('100%')

          TextInput({ text: this.editNote, placeholder: '备注（可选）' })
            .height(42)
            .backgroundColor('#f2f5f7')
            .borderRadius(10)
            .onChange((val: string) => {
              this.editNote = val
            })

          Row({ space: 10 }) {
            Button('取消')
              .layoutWeight(1)
              .height(42)
              .fontColor('#6d7680')
              .backgroundColor('#edf0f2')
              .borderRadius(10)
              .onClick(() => {
                this.showEditPanel = false
              })
            Button('保存修改')
              .layoutWeight(1)
              .height(42)
              .fontColor(Color.White)
              .backgroundColor('#4ecdc4')
              .borderRadius(10)
              .onClick(() => {
                this.saveEdit()
              })
          }
          .width('100%')

          Button('删除该账单')
            .width('100%')
            .height(40)
            .fontSize(14)
            .fontColor('#ff6b6b')
            .backgroundColor('#fff2f2')
            .borderRadius(10)
            .onClick(() => {
              const item = this.allBills.find((entry: Transaction) => entry.id === this.editId)
              if (item) {
                this.requestDelete(item)
              } else {
                this.requestDelete(new Transaction(this.editType, Number(this.editAmountText) || 0, this.editCategory, this.editAccount, this.editDate, this.editTitle, this.editNote))
                this.deleteId = this.editId
              }
            })
        }
        .width('100%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius({ topLeft: 20, topRight: 20 })
        .position({ x: 0, y: '42%' })
      }
      .width('100%')
      .height('100%')
      .zIndex(999)
    }
  }

  @Builder
  private deleteDialog() {
    if (this.showDeleteDialog) {
      Stack() {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(Color.Black)
          .opacity(0.38)
          .onClick(() => {
            this.showDeleteDialog = false
          })

        Column({ space: 12 }) {
          Text('确认删除该账单吗？')
            .fontSize(19)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1f1f1f')
          Text(this.deleteTitle)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor('#2f3741')
          Text(`金额：${this.deleteAmountText}`)
            .fontSize(14)
            .fontColor('#7c8794')

          Row({ space: 10 }) {
            Button('取消')
              .layoutWeight(1)
              .height(40)
              .fontColor('#6d7680')
              .backgroundColor('#edf0f2')
              .borderRadius(10)
              .onClick(() => {
                this.showDeleteDialog = false
              })
            Button('确认删除')
              .layoutWeight(1)
              .height(40)
              .fontColor(Color.White)
              .backgroundColor('#ff6b6b')
              .borderRadius(10)
              .onClick(() => {
                this.confirmDelete()
              })
          }
          .width('100%')
        }
        .width('84%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius(16)
      }
      .width('100%')
      .height('100%')
      .zIndex(1000)
    }
  }

  build() {
    Stack() {
      Column({ space: 10 }) {
        this.topHeader()
        this.summaryCard()
        this.filterPanel()

        if (this.loading) {
          Column({ space: 10 }) {
            LoadingProgress()
              .width(36)
              .height(36)
              .color('#4ecdc4')
            Text('正在加载账单...')
              .fontSize(13)
              .fontColor('#8d97a1')
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
        } else if (this.listData.length === 0) {
          Column({ space: 10 }) {
            SymbolGlyph($r('sys.symbol.airplane'))
              .fontSize(32)
              .fontColor(['#b6bec7'])
            Text('暂无符合条件的账单')
              .fontSize(14)
              .fontColor('#8d97a1')
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
        } else {
          List({ space: 12 }) {
            ForEach(this.groupedBills, (group: BillDateGroup) => {
              ListItem() {
                Column({ space: 8 }) {
                  Text(group.dateTitle)
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor('#5f6b76')
                    .padding({ left: 4, top: 2, bottom: 2 })
                    .width('100%')
                  ForEach(group.bills, (item: Transaction) => {
                    this.billItem(item)
                  }, (item: Transaction) => `${item.id}-${item.date}`)
                }
                .width('100%')
              }
            }, (group: BillDateGroup) => group.dateKey)
          }
          .layoutWeight(1)
          .width('100%')
          .padding({ left: 2, right: 2 })
          .scrollBar(BarState.Off)
        }
      }
      .width('100%')
      .height('100%')
      .padding(10)
      .backgroundColor('#f4f6f8')
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])

      this.editPanel()
      this.deleteDialog()
    }
    .width('100%')
    .height('100%')
  }
}
