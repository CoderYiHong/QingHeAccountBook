import { BusinessError } from '@ohos.base';
import { InterfaceResult, PageParam } from 'utils';
import { BillDialog } from '../model/BillConstant';
import { OperationLog, Transaction } from '../model/BillModel';
import { TransactionServiceImpl } from '../service/impl/BillServiceImpl';

export interface CountOfInAndEx {
  income: number
  expenditure: number
}

export class TransactionController {
  private service: TransactionServiceImpl;

  constructor(service: TransactionServiceImpl) {
    this.service = service;
  }

  addBill(
    type: number,
    amount: number,
    category: number,
    accountCategory: number,
    date: number,
    title: string,
    note?: string
  ): InterfaceResult<string> {
    try {
      console.log(BillDialog, `当前账单分类：${category}`);
      const transaction = new Transaction(type, amount, category, accountCategory, date, title, note);
      const id = this.service.addTransaction(transaction);
      this.service.addOperationLog(new OperationLog(1, `新增账单：${title}`, id, 1, JSON.stringify(transaction)));
      return InterfaceResult.success('新增成功');
    } catch (err) {
      const error = err as BusinessError;
      return InterfaceResult.fail(error.message, 500);
    }
  }

  updateBill(transaction: Transaction): InterfaceResult<string> {
    try {
      this.service.updateTransaction(transaction);
      this.service.addOperationLog(
        new OperationLog(
          2,
          `修改账单：${transaction.title}`,
          transaction.id,
          1,
          JSON.stringify(transaction)
        )
      );
      return InterfaceResult.success('更新成功');
    } catch (err) {
      const error = err as BusinessError;
      return InterfaceResult.fail(`更新失败，原因：${error.message}`, 500);
    }
  }

  deleteBill(id: number): InterfaceResult<string> {
    try {
      this.service.deleteTransaction(id);
      this.service.addOperationLog(new OperationLog(3, `删除账单：ID=${id}`, id, 1));
      return InterfaceResult.success('删除成功');
    } catch (err) {
      const error = err as BusinessError;
      return InterfaceResult.fail(`删除失败，原因：${error.message}`, 500);
    }
  }

  getOperationLogs(limit: number = 200): InterfaceResult<OperationLog[] | string> {
    try {
      const data = this.service.getOperationLogs(limit);
      return InterfaceResult.successWithData(data, '获取成功');
    } catch (err) {
      const error = err as BusinessError;
      return InterfaceResult.fail(`获取日志失败，原因：${error.message}`, 500);
    }
  }

  getBillList(): InterfaceResult<Transaction[] | string> {
    try {
      const data = this.service.getAllTransactions();
      return InterfaceResult.successWithData(data, '获取成功');
    } catch (err) {
      console.error('获取账单列表失败', JSON.stringify(err));
      return InterfaceResult.fail('获取失败', 500);
    }
  }

  getBillListByPage(pageParam: PageParam, extraData: Date): InterfaceResult<Transaction[] | string> {
    console.log(BillDialog, `查询参数：${JSON.stringify(pageParam)}，日期：${extraData.getTime()}`);
    try {
      const data = this.service.getListByPage(pageParam, extraData);
      return InterfaceResult.successWithData(data, '获取成功');
    } catch (err) {
      console.error(BillDialog, '获取账单列表失败', JSON.stringify(err));
      return InterfaceResult.fail('获取失败', 500);
    }
  }

  getCountOfInAndEx(): InterfaceResult<CountOfInAndEx | string> {
    try {
      const data = this.service.getCountOfInAndEx();
      return InterfaceResult.successWithData(data, '获取成功');
    } catch (err) {
      console.error(BillDialog, '获取收支概览失败', JSON.stringify(err));
      return InterfaceResult.fail('获取失败', 500);
    }
  }

  getExpenditureClassCount(): InterfaceResult<Record<number, number> | string> {
    try {
      const now = new Date();
      const startDate = new Date(now.getFullYear(), now.getMonth(), 1);
      const endDate = new Date(now.getFullYear(), now.getMonth() + 1, 0, 23, 59, 59, 999);
      const data = this.service.getExpenseByCategory(startDate, endDate);
      return InterfaceResult.successWithData(data, '获取成功');
    } catch (err) {
      console.error(BillDialog, '获取消费画像失败', JSON.stringify(err));
      return InterfaceResult.fail('获取失败', 500);
    }
  }

  searchBills(
    type?: number,
    category?: number,
    startDate?: number,
    endDate?: number
  ): InterfaceResult<Transaction[] | string> {
    try {
      const data = this.service.queryTransactions(type, category, startDate, endDate);
      return InterfaceResult.successWithData(data, '获取成功');
    } catch (err) {
      console.error('查询账单失败', JSON.stringify(err));
      return InterfaceResult.fail('获取失败', 500);
    }
  }
}
