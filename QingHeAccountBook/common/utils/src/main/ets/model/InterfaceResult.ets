export class InterfaceResult<T> {
  success: boolean;   // 是否成功
  message: string;    // 提示信息
  data?: T;           // 返回的数据（可选）
  code?: number;      // 业务状态码（可选）

  constructor(success: boolean, message: string, data?: T, code?: number) {
    this.success = success;
    this.message = message;
    this.data = data;
    this.code = code;
  }

  // 成功（无数据）
  static success<T>(message: string = '操作成功'): InterfaceResult<T> {
    return new InterfaceResult<T>(true, message);
  }

  // 成功（带数据）
  static successWithData<T>(data: T, message: string = '操作成功'): InterfaceResult<T> {
    return new InterfaceResult<T>(true, message, data);
  }

  // 失败
  static fail<T>(message: string = '操作失败', code?: number): InterfaceResult<T> {
    return new InterfaceResult<T>(false, message, undefined, code);
  }

  // 判断是否成功
  isSuccess(): boolean {
    return this.success;
  }

  // 获取数据（仅在成功时有意义）
  getData(): T | undefined {
    return this.data;
  }
}