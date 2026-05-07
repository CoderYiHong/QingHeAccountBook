import { PageParam } from 'utils';
import { CountOfInAndEx } from '../../controller/BillController';
import { TransactionDao } from '../../mapper/BillMapper';
import { BillDialog } from '../../model/BillConstant';
import { OperationLog, Transaction } from '../../model/BillModel';
import { TransactionService } from '../BillService';

export class TransactionServiceImpl implements TransactionService {
  private dao: TransactionDao;

  constructor(dao: TransactionDao) {
    this.dao = dao;
  }

  addTransaction(transaction: Transaction): number {
    this.validateTransaction(transaction);
    return this.dao.insert(transaction);
  }

  updateTransaction(transaction: Transaction): void {
    if (!transaction.id) {
      throw new Error('Cannot update transaction without id');
    }
    this.validateTransaction(transaction);
    this.dao.update(transaction);
  }

  deleteTransaction(id: number): void {
    if (id <= 0) {
      throw new Error('Invalid transaction id');
    }
    this.dao.deleteById(id);
  }

  addOperationLog(log: OperationLog): number {
    return this.dao.insertOperationLog(log);
  }

  getOperationLogs(limit: number = 200): OperationLog[] {
    return this.dao.queryOperationLogs(limit);
  }

  getAllTransactions(): Transaction[] {
    return this.dao.queryAll(true);
  }

  getCountOfInAndEx(): CountOfInAndEx {
    const incomeArray: Transaction[] = this.dao.queryByCondition(0);
    const expenditureArray: Transaction[] = this.dao.queryByCondition(1);
    const data: CountOfInAndEx = {
      income: incomeArray.reduce((acc, val) => acc + val.amount, 0),
      expenditure: expenditureArray.reduce((acc, val) => acc + val.amount, 0)
    };
    console.log(BillDialog, `收支汇总：${JSON.stringify(data)}`);
    return data;
  }

  getListByPage(pageParam: PageParam, extraData: Date): Transaction[] {
    return this.dao.queryByPage(pageParam, extraData);
  }

  queryTransactions(
    type?: number,
    category?: number,
    startDate?: number,
    endDate?: number
  ): Transaction[] {
    return this.dao.queryByCondition(type, category, startDate, endDate);
  }

  getExpenseByCategory(startDate: Date, endDate: Date): Record<number, number> {
    const transactions = this.dao.queryByCondition(1, undefined, startDate.getTime(), endDate.getTime());
    const result: Record<number, number> = {};
    for (const t of transactions) {
      const category = t.category;
      result[category] = (result[category] || 0) + t.amount;
    }
    return result;
  }

  private validateTransaction(transaction: Transaction): void {
    if (transaction.amount <= 0) {
      throw new Error('Amount must be greater than 0');
    }
    if (!transaction.title || transaction.title.trim().length === 0) {
      throw new Error('Title cannot be empty');
    }
    if (transaction.type !== 0 && transaction.type !== 1) {
      throw new Error('Type must be 0 (income) or 1 (expense)');
    }
  }
}
