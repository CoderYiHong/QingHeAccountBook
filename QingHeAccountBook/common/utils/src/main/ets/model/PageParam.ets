export class PageParam {
  pageSize: number
  pageNum: number
  constructor(pageSize: number, pageNum: number) {
    this.pageSize = pageSize
    this.pageNum = pageNum
  }
}