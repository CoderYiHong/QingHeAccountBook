import { relationalStore } from "@kit.ArkData";
import { InitDatabase, PageParam } from "utils";
import { BillDialog } from "../model/BillConstant";
import { OperationLog, Transaction } from "../model/BillModel";


const TABLE_NAME: string = 'transactions'
const LOG_TABLE_NAME: string = 'operation_logs'

export class TransactionDao {
  static rdbStore: relationalStore.RdbStore | null = null;

  private static checkStore(): relationalStore.RdbStore {
    if (!TransactionDao.rdbStore) {
      console.log(BillDialog, '当前数据库实例为空，重新获取')
      TransactionDao.rdbStore = InitDatabase.contactDataRdbStore
      console.log(BillDialog, '数据库实例获取成功', TransactionDao.rdbStore)
    }
    return TransactionDao.rdbStore;
  }

  // 插入账单
  insert(transaction: Transaction): number {
    const store = TransactionDao.checkStore();
    console.log(BillDialog, store)
    const valueBucket: relationalStore.ValuesBucket = {
      type: transaction.type,
      amount: transaction.amount,
      category: transaction.category,
      account_category: transaction.accountCategory,
      date: transaction.date,
      title: transaction.title,
      note: transaction.note || null
    };
    console.log(BillDialog, JSON.stringify(valueBucket), TABLE_NAME)
    return store.insertSync(TABLE_NAME, valueBucket)
  }

  // 根据页数来获取账单列表数据
  queryByPage(pageParam: PageParam, extraData: Date): Transaction[] {
    const store = TransactionDao.checkStore()
    const offset = (pageParam.pageNum - 1) * pageParam.pageSize

    const startDate = new Date(extraData)
    startDate.setHours(0, 0, 0, 0)

    const endDate = new Date(extraData)
    endDate.setHours(23, 59, 59, 999)

    const sql = `
    SELECT * FROM ${TABLE_NAME} WHERE date between ${startDate.getTime()} and ${endDate.getTime()}
    LIMIT ${pageParam.pageSize} OFFSET ${offset}`

    console.log(BillDialog, `完成数据填充后的SQL语句为: ${sql}`)

    const resultSet: relationalStore.ResultSet = store.querySqlSync(sql)

    let transaction: Transaction[] = []


    while (resultSet.goToNextRow()) {
      transaction.push(this.toTransaction(resultSet))
    }

    resultSet.close()
    return transaction
  }

  // 根据id更新账单
  update(transaction: Transaction): number {
    if (!transaction.id) {
      throw new Error('Transaction id is required for update');
    }
    const store = TransactionDao.checkStore();
    const valueBucket: relationalStore.ValuesBucket = {
      type: transaction.type,
      amount: transaction.amount,
      category: transaction.category,
      date: transaction.date,
      title: transaction.title,
      note: transaction.note || null,
      updated_at: Math.floor(Date.now() / 1000)  // 手动更新时间戳
    };
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', transaction.id);
    return store.updateSync(valueBucket, predicates);
  }

  // 根据id删除账单
  deleteById(id: number): number {
    const store = TransactionDao.checkStore();
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', id);
    return store.deleteSync(predicates);
  }

  // 根据id查询单条账单
  queryById(id: number): Transaction | null {
    const store = TransactionDao.checkStore();
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', id);
    const resultSet = store.querySync(predicates);
    if (resultSet.goToNextRow()) {
      const transaction = this.toTransaction(resultSet);
      resultSet.close();
      return transaction;
    }
    resultSet.close();
    return null;
  }

  insertOperationLog(log: OperationLog): number {
    const store = TransactionDao.checkStore()
    const valueBucket: relationalStore.ValuesBucket = {
      log_type: log.logType,
      message: log.message,
      transaction_id: log.transactionId ?? null,
      user_id: log.userId ?? null,
      extra: log.extra ?? null,
      created_at: Math.floor(log.createdAt / 1000)
    }
    return store.insertSync(LOG_TABLE_NAME, valueBucket)
  }

  queryOperationLogs(limit: number = 200): OperationLog[] {
    const store = TransactionDao.checkStore()
    const resultSet = store.querySqlSync(`
      SELECT id, log_type, message,
      COALESCE(transaction_id, -1) as transaction_id,
      COALESCE(user_id, -1) as user_id,
      COALESCE(extra, '') as extra,
      created_at
      FROM ${LOG_TABLE_NAME}
      ORDER BY created_at DESC
      LIMIT ${limit}
    `)
    const logs: OperationLog[] = []
    while (resultSet.goToNextRow()) {
      logs.push(this.toOperationLog(resultSet))
    }
    resultSet.close()
    return logs
  }

  // 查询所有账单（按日期倒序）
  queryAll(orderByDateDesc: boolean = true): Transaction[] {
    const store = TransactionDao.checkStore();
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    if (orderByDateDesc) {
      predicates.orderByDesc('date');
    } else {
      predicates.orderByAsc('date');
    }
    const resultSet = store.querySync(predicates)
    const transactions: Transaction[] = []
    while (resultSet.goToNextRow()) {
      transactions.push(this.toTransaction(resultSet))
    }
    console.log(BillDialog, `查询到结果为: ${JSON.stringify(transactions)}`)
    resultSet.close()
    return transactions
  }

  // 按条件查询（支持类型、类别、日期范围）
  queryByCondition(
    type?: number,
    category?: number,
    startDate?: number,
    endDate?: number
  ): Transaction[] {
    const store = TransactionDao.checkStore();
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    if (type !== undefined) {
      predicates.equalTo('type', type);
    }
    if (category !== undefined) {
      predicates.equalTo('category', category);
    }
    if (startDate !== undefined) {
      predicates.greaterThanOrEqualTo('date', startDate);
    }
    if (endDate !== undefined) {
      predicates.lessThanOrEqualTo('date', endDate);
    }
    predicates.orderByDesc('date');
    const resultSet = store.querySync(predicates);
    const transactions: Transaction[] = [];
    while (resultSet.goToNextRow()) {
      transactions.push(this.toTransaction(resultSet));
    }
    resultSet.close();
    return transactions;
  }

  // 统计某时间范围内的总收入/支出
  getTotalAmountByType(type: number, startDate: number, endDate: number): number {
    const store = TransactionDao.checkStore();
    const sql = `
      SELECT COALESCE(SUM(amount), 0) as total
      FROM ${TABLE_NAME}
      WHERE type = ? AND date BETWEEN ? AND ?
    `;
    const resultSet = store.querySqlSync(sql, [type, startDate, endDate]);
    let total = 0;
    if (resultSet.goToNextRow()) {
      total = resultSet.getDouble(resultSet.getColumnIndex('total'));
    }
    resultSet.close();
    return total;
  }

  // 将 ResultSet 当前行转换为 Transaction 对象
  private toTransaction(resultSet: relationalStore.ResultSet): Transaction {
    const id = resultSet.getLong(resultSet.getColumnIndex('id'));
    const type = resultSet.getLong(resultSet.getColumnIndex('type'));
    const amount = resultSet.getDouble(resultSet.getColumnIndex('amount'));
    const category = resultSet.getLong(resultSet.getColumnIndex('category'));
    const accountCategory = resultSet.getLong(resultSet.getColumnIndex('account_category'))
    const date = resultSet.getLong(resultSet.getColumnIndex('date'));
    const title = resultSet.getString(resultSet.getColumnIndex('title'));
    const note = resultSet.getString(resultSet.getColumnIndex('note'));
    const created_at = resultSet.getLong(resultSet.getColumnIndex('created_at'));
    const updated_at = resultSet.getLong(resultSet.getColumnIndex('updated_at'));

    const transaction = new Transaction(type, amount, category, accountCategory, date, title, note);
    transaction.id = id;
    transaction.created_at = created_at;
    transaction.updated_at = updated_at;
    return transaction;
  }

  private toOperationLog(resultSet: relationalStore.ResultSet): OperationLog {
    const id = resultSet.getLong(resultSet.getColumnIndex('id'))
    const logType = resultSet.getLong(resultSet.getColumnIndex('log_type'))
    const message = resultSet.getString(resultSet.getColumnIndex('message'))
    const transactionIdRaw = resultSet.getLong(resultSet.getColumnIndex('transaction_id'))
    const userIdRaw = resultSet.getLong(resultSet.getColumnIndex('user_id'))
    const extraRaw = resultSet.getString(resultSet.getColumnIndex('extra'))
    const createdAtSeconds = resultSet.getLong(resultSet.getColumnIndex('created_at'))
    const log = new OperationLog(
      logType,
      message,
      transactionIdRaw >= 0 ? transactionIdRaw : undefined,
      userIdRaw >= 0 ? userIdRaw : undefined,
      extraRaw.length > 0 ? extraRaw : undefined,
      createdAtSeconds * 1000
    )
    log.id = id
    return log
  }
}
