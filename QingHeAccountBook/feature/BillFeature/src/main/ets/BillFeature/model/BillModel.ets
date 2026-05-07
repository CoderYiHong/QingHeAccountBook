export class Transaction {
  id?: number;
  type: number;            // 0: 收入, 1: 支出
  amount: number;
  category: number;
  accountCategory: number;
  date: number;
  title: string;
  note?: string;
  created_at?: number;
  updated_at?: number;

  constructor(
    type: number,
    amount: number,
    category: number,
    accountCategory: number,
    date: number,
    title: string,
    note?: string
  ) {
    this.type = type;
    this.amount = amount;
    this.category = category;
    this.accountCategory = accountCategory;
    this.date = date;
    this.title = title;
    this.note = note;
  }

  setId(id: number) {
    this.id = id;
  }
  getId(): number | undefined {
    return this.id;
  }
  setType(type: number) {
    this.type = type;
  }
  getType(): number {
    return this.type;
  }
  setAmount(amount: number) {
    this.amount = amount;
  }
  getAmount(): number {
    return this.amount;
  }
  setCategory(category: number) {
    this.category = category;
  }
  getCategory(): number {
    return this.category;
  }
  setAccountCategory(accountCategory: number) {
    this.accountCategory = accountCategory;
  }
  getAccountCategory(): number {
    return this.accountCategory;
  }
  setDate(date: number) {
    this.date = date;
  }
  getDate(): number {
    return this.date;
  }
  setTitle(title: string) {
    this.title = title;
  }
  getTitle(): string {
    return this.title;
  }
  setNote(note: string) {
    this.note = note;
  }
  getNote(): string | undefined {
    return this.note;
  }
  setCreateAt(createAt: number) {
    this.created_at = createAt;
  }
  getCreateAt(): number | undefined {
    return this.created_at;
  }
  setUpdateAt(updateAt: number) {
    this.updated_at = updateAt;
  }
  getUpdateAt(): number | undefined {
    return this.updated_at;
  }
  toString(): string {
    return `Transaction{id=${this.id ?? 'null'}, type=${this.type}, amount=${this.amount}, ` +
      `category=${this.category}, accountCategory=${this.accountCategory}, date=${this.date}, ` +
      `title='${this.title}', note=${this.note ?? 'null'}, created_at=${this.created_at ?? 'null'}, ` +
      `updated_at=${this.updated_at ?? 'null'}}`;
  }
}

export class OperationLog {
  id?: number;
  logType: number;
  message: string;
  transactionId?: number;
  userId?: number;
  extra?: string;
  createdAt: number;

  constructor(
    logType: number,
    message: string,
    transactionId?: number,
    userId?: number,
    extra?: string,
    createdAt: number = Date.now()
  ) {
    this.logType = logType;
    this.message = message;
    this.transactionId = transactionId;
    this.userId = userId;
    this.extra = extra;
    this.createdAt = createdAt;
  }
}

export const operationTypeMap: Record<number, string> = {
  1: '新增',
  2: '修改',
  3: '删除'
};

export const incomeCategoryCodes: number[] = [1, 2, 3, 14];
export const expenditureCategoryCodes: number[] = [4, 5, 6, 7, 8, 9, 10, 11, 12, 13];

export const categoryMap: Record<number, string> = {
  1: '工资',
  2: '兼职',
  3: '奖金',
  4: '餐饮',
  5: '交通',
  6: '购物',
  7: '娱乐',
  8: '住房',
  9: '生活用品',
  10: '医疗',
  11: '学习',
  12: '通讯',
  13: '生活缴费',
  14: '生活费'
};

export const iconMap: Record<number, Resource> = {
  1: $r('sys.symbol.wallet_fill'),
  2: $r('sys.symbol.wallet_fill'),
  3: $r('sys.symbol.wallet_fill'),
  4: $r('sys.symbol.fork_knife_fill'),
  5: $r('sys.symbol.airplane_fill'),
  6: $r('sys.symbol.cart_fill'),
  7: $r('sys.symbol.music_fill'),
  8: $r('sys.symbol.building_fill'),
  9: $r('sys.symbol.cart_fill'),
  10: $r('sys.symbol.drug'),
  11: $r('sys.symbol.wallet_fill'),
  12: $r('sys.symbol.bank_card'),
  13: $r('sys.symbol.building_fill'),
  14: $r('sys.symbol.wallet_fill')
};

export const accountCategory: Record<number, AccountCategoryInfo> = {
  0: { icon: $r('sys.symbol.wechat'), name: '微信' },
  1: { icon: $r('sys.symbol.wallet_fill'), name: '支付宝' },
  2: { icon: $r('sys.symbol.bank_card'), name: '银行卡' },
  3: { icon: $r('sys.symbol.wallet_fill'), name: '现金' }
};

interface AccountCategoryInfo {
  icon: Resource;
  name: string;
}
