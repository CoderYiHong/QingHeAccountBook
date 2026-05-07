import { relationalStore } from '@kit.ArkData';

export const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'yihongDB.db',
  securityLevel: relationalStore.SecurityLevel.S1
}

// transactions: type 统一为 0=收入，1=支出。
export const SQL_CREATE_TABLE_1: string = `CREATE TABLE IF NOT EXISTS transactions (
                                              id INTEGER PRIMARY KEY AUTOINCREMENT,
                                              type INTEGER NOT NULL CHECK (type IN (0, 1)),
                                              amount REAL NOT NULL CHECK (amount > 0),
                                              category INTEGER NOT NULL,
                                              account_category INTEGER NOT NULL,
                                              date INTEGER NOT NULL,
                                              title TEXT NOT NULL,
                                              note TEXT,
                                              created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                                              updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                                            );`

// operation_logs: log_type 统一为 1=新增，2=修改，3=删除。
export const SQL_CREATE_TABLE_2: string = `CREATE TABLE IF NOT EXISTS operation_logs(
                                              id INTEGER PRIMARY KEY AUTOINCREMENT,
                                              log_type INTEGER NOT NULL,
                                              message TEXT NOT NULL,
                                              transaction_id INTEGER,
                                              user_id INTEGER,
                                              extra TEXT,
                                              created_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now'))
                                            );`
