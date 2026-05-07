import { InitDatabase } from "utils";
import { TransactionController } from "./controller/BillController";
import { TransactionDao } from "./mapper/BillMapper";
import { BillDialog } from "./model/BillConstant";
import { TransactionServiceImpl } from "./service/impl/BillServiceImpl";

export class BillController {
  static transactionController: TransactionController

  static initBillController() {
    console.log(BillDialog, '开始初始化接口相关用法')
    const dao = new TransactionDao();
    const service = new TransactionServiceImpl(dao);
    TransactionDao.rdbStore = InitDatabase.contactDataRdbStore
    BillController.transactionController = new TransactionController(service);
  }
}
