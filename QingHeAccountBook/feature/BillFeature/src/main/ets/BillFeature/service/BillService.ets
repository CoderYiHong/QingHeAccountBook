import { CountOfInAndEx } from "../controller/BillController";
import { OperationLog, Transaction } from "../model/BillModel";

export interface TransactionService {
  addTransaction(transaction: Transaction): number
  updateTransaction(transaction: Transaction): void
  deleteTransaction(id: number): void
  addOperationLog(log: OperationLog): number
  getOperationLogs(limit?: number): OperationLog[]
  getAllTransactions(): Transaction[]
  queryTransactions(
    type?: number,
    category?: number,
    startDate?: number,
    endDate?: number
  ): Transaction[]
  // getMonthlyStatistics(year: number, month: number): Promise<{ income: number; expense: number }>
  getExpenseByCategory(startDate: Date, endDate: Date): Record<number, number>
  getCountOfInAndEx(): CountOfInAndEx
}
