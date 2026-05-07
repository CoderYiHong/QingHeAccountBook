import { relationalStore } from '@kit.ArkData';
import { SQL_CREATE_TABLE_1, SQL_CREATE_TABLE_2, STORE_CONFIG } from '../tableConstant/tableConstant';

const dialogMessage: string = 'InitDatabase: ';

interface DemoBillSeed {
  type: number
  amount: number
  category: number
  accountCategory: number
  dateText: string
  title: string
  note: string
}

interface DemoLogSeed {
  logType: number
  message: string
  transactionId?: number
  extra?: string
  dateText: string
}

export class InitDatabase {
  static contactDataRdbStore: relationalStore.RdbStore
  static TABLE_FIRST_NAME = 'transactions'

  static createNow(context: Context) {
    relationalStore.getRdbStore(context, STORE_CONFIG, (err, store) => {
      if (err) {
        console.error(dialogMessage, '初始化数据库失败，原因：', err)
        return
      }

      store.executeSql(SQL_CREATE_TABLE_1, (tableErr) => {
        if (tableErr) {
          console.error(dialogMessage, '创建账单表失败，原因：', tableErr)
          return
        }

        store.executeSql(SQL_CREATE_TABLE_2, (logErr) => {
          if (logErr) {
            console.error(dialogMessage, '创建日志表失败，原因：', logErr)
            return
          }

          InitDatabase.contactDataRdbStore = store
          InitDatabase.seedDemoDataIfNeeded(store)
          console.log(dialogMessage, '数据库初始化完成')
        })
      })
    })
  }

  private static toTimestamp(dateText: string): number {
    return new Date(dateText).getTime()
  }

  private static toSecondTimestamp(dateText: string): number {
    return Math.floor(InitDatabase.toTimestamp(dateText) / 1000)
  }

  private static getTransactionCount(store: relationalStore.RdbStore): number {
    const resultSet = store.querySqlSync('SELECT COUNT(*) AS count FROM transactions')
    let count = 0
    if (resultSet.goToNextRow()) {
      count = resultSet.getLong(resultSet.getColumnIndex('count'))
    }
    resultSet.close()
    return count
  }

  private static insertDemoBill(store: relationalStore.RdbStore, bill: DemoBillSeed): number {
    const createdAt = InitDatabase.toSecondTimestamp(bill.dateText)
    const valueBucket: relationalStore.ValuesBucket = {
      type: bill.type,
      amount: bill.amount,
      category: bill.category,
      account_category: bill.accountCategory,
      date: InitDatabase.toTimestamp(bill.dateText),
      title: bill.title,
      note: bill.note,
      created_at: createdAt,
      updated_at: createdAt
    }
    return store.insertSync('transactions', valueBucket)
  }

  private static insertDemoLog(store: relationalStore.RdbStore, log: DemoLogSeed): void {
    const valueBucket: relationalStore.ValuesBucket = {
      log_type: log.logType,
      message: log.message,
      transaction_id: log.transactionId ?? null,
      user_id: 1,
      extra: log.extra ?? null,
      created_at: InitDatabase.toSecondTimestamp(log.dateText)
    }
    store.insertSync('operation_logs', valueBucket)
  }

  private static seedDemoDataIfNeeded(store: relationalStore.RdbStore): void {
    const count = InitDatabase.getTransactionCount(store)
    if (count > 0) {
      console.log(dialogMessage, `已有 ${count} 条账单数据，跳过演示数据初始化`)
      return
    }

    const demoBills: DemoBillSeed[] = [
      { type: 0, amount: 3500, category: 1, accountCategory: 2, dateText: '2026-04-01T09:00:00', title: '工资收入', note: '4月工资到账' },
      { type: 1, amount: 8, category: 4, accountCategory: 0, dateText: '2026-04-02T08:10:00', title: '早餐', note: '包子和豆浆' },
      { type: 1, amount: 18, category: 4, accountCategory: 0, dateText: '2026-04-03T12:20:00', title: '午餐', note: '工作日午餐' },
      { type: 1, amount: 6, category: 5, accountCategory: 1, dateText: '2026-04-04T18:30:00', title: '地铁出行', note: '市内交通' },
      { type: 1, amount: 56, category: 11, accountCategory: 2, dateText: '2026-04-05T15:00:00', title: '购买书籍', note: '毕业设计参考书' },
      { type: 1, amount: 89, category: 6, accountCategory: 0, dateText: '2026-04-06T19:15:00', title: '超市购物', note: '日用品和零食' },
      { type: 1, amount: 35, category: 7, accountCategory: 1, dateText: '2026-04-07T20:00:00', title: '电影娱乐', note: '周末电影票' },
      { type: 0, amount: 600, category: 2, accountCategory: 0, dateText: '2026-04-08T10:00:00', title: '兼职收入', note: '周末兼职结算' },
      { type: 1, amount: 22, category: 4, accountCategory: 0, dateText: '2026-04-09T12:30:00', title: '晚餐', note: '简餐' },
      { type: 1, amount: 50, category: 12, accountCategory: 1, dateText: '2026-04-10T09:40:00', title: '手机话费', note: '月度通信费用' },
      { type: 1, amount: 14, category: 5, accountCategory: 1, dateText: '2026-04-11T17:45:00', title: '公交出行', note: '往返车费' },
      { type: 1, amount: 32, category: 10, accountCategory: 0, dateText: '2026-04-12T16:20:00', title: '药品购买', note: '常用药品' },
      { type: 1, amount: 28, category: 4, accountCategory: 0, dateText: '2026-04-13T18:50:00', title: '晚餐', note: '外卖' },
      { type: 1, amount: 16, category: 4, accountCategory: 3, dateText: '2026-04-14T08:25:00', title: '早餐', note: '现金支付' },
      { type: 0, amount: 300, category: 3, accountCategory: 2, dateText: '2026-04-15T14:00:00', title: '奖金收入', note: '项目奖励' },
      { type: 1, amount: 800, category: 8, accountCategory: 2, dateText: '2026-04-16T09:00:00', title: '房租', note: '4月房租' },
      { type: 1, amount: 42, category: 6, accountCategory: 0, dateText: '2026-04-17T20:10:00', title: '水果零食', note: '超市采购' },
      { type: 1, amount: 25, category: 4, accountCategory: 1, dateText: '2026-04-18T12:05:00', title: '午餐', note: '食堂充值' },
      { type: 1, amount: 68, category: 9, accountCategory: 0, dateText: '2026-04-19T15:30:00', title: '洗漱用品', note: '生活用品补充' },
      { type: 1, amount: 120, category: 13, accountCategory: 2, dateText: '2026-04-20T10:15:00', title: '水电费', note: '宿舍水电费' },
      { type: 1, amount: 12, category: 5, accountCategory: 1, dateText: '2026-04-21T18:40:00', title: '共享单车', note: '短途出行' },
      { type: 1, amount: 45, category: 4, accountCategory: 0, dateText: '2026-04-22T19:10:00', title: '聚餐', note: '同学聚餐' },
      { type: 1, amount: 39, category: 6, accountCategory: 0, dateText: '2026-04-23T21:00:00', title: '文具购买', note: '笔记本和签字笔' },
      { type: 1, amount: 18, category: 4, accountCategory: 3, dateText: '2026-04-24T12:15:00', title: '午餐', note: '现金支付' },
      { type: 1, amount: 99, category: 11, accountCategory: 1, dateText: '2026-04-25T11:00:00', title: '网课会员', note: '学习课程会员' },
      { type: 1, amount: 27, category: 7, accountCategory: 0, dateText: '2026-04-26T20:30:00', title: '游戏娱乐', note: '休闲娱乐' },
      { type: 1, amount: 30, category: 12, accountCategory: 1, dateText: '2026-04-27T09:30:00', title: '流量包', note: '补充流量' },
      { type: 1, amount: 45, category: 9, accountCategory: 0, dateText: '2026-04-28T17:20:00', title: '宿舍用品', note: '收纳和清洁用品' },
      { type: 1, amount: 15, category: 5, accountCategory: 1, dateText: '2026-04-29T08:45:00', title: '交通出行', note: '地铁换乘' },
      { type: 1, amount: 23, category: 4, accountCategory: 0, dateText: '2026-04-30T18:30:00', title: '晚餐', note: '月底晚餐' },
      { type: 0, amount: 1000, category: 14, accountCategory: 2, dateText: '2026-05-01T09:30:00', title: '生活费', note: '5月生活费' },
      { type: 1, amount: 10, category: 4, accountCategory: 0, dateText: '2026-05-01T08:20:00', title: '早餐', note: '假期早餐' },
      { type: 1, amount: 12, category: 5, accountCategory: 1, dateText: '2026-05-02T10:00:00', title: '交通出行', note: '公交和地铁' },
      { type: 1, amount: 22, category: 4, accountCategory: 0, dateText: '2026-05-03T12:30:00', title: '午餐', note: '5月3日午餐' },
      { type: 1, amount: 66, category: 11, accountCategory: 2, dateText: '2026-05-03T20:00:00', title: '论文资料打印', note: '毕业设计材料' }
    ]

    const firstIds: number[] = []
    demoBills.forEach((bill: DemoBillSeed) => {
      firstIds.push(InitDatabase.insertDemoBill(store, bill))
    })

    const logs: DemoLogSeed[] = [
      { logType: 1, message: '初始化4月至5月演示账单数据', extra: JSON.stringify({ count: demoBills.length }), dateText: '2026-05-03T20:30:00' },
      { logType: 1, message: '新增工资收入账单', transactionId: firstIds[0], dateText: '2026-04-01T09:05:00' },
      { logType: 1, message: '新增餐饮支出账单', transactionId: firstIds[1], dateText: '2026-04-02T08:15:00' },
      { logType: 1, message: '新增交通支出账单', transactionId: firstIds[3], dateText: '2026-04-04T18:35:00' },
      { logType: 1, message: '新增学习支出账单', transactionId: firstIds[4], dateText: '2026-04-05T15:05:00' }
    ]
    logs.forEach((log: DemoLogSeed) => {
      InitDatabase.insertDemoLog(store, log)
    })

    console.log(dialogMessage, `已初始化 ${demoBills.length} 条演示账单数据`)
  }

  static resetDatabaseNow() {
    InitDatabase.contactDataRdbStore.executeSql('DROP TABLE IF EXISTS transactions;', (err) => {
      if (err) {
        console.error(dialogMessage, '删除账单表失败')
        return
      }
      console.log(dialogMessage, '删除账单表成功')
    })
    InitDatabase.contactDataRdbStore.executeSql('DROP TABLE IF EXISTS operation_logs;', (err) => {
      if (err) {
        console.error(dialogMessage, '删除日志表失败')
        return
      }
      console.log(dialogMessage, '删除日志表成功')
    })
  }
}
