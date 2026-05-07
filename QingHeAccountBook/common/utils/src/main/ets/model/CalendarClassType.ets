// export interface time {
//   year: string
//   month: string
//   day: string
//   day_person: number
//   day_people: string
// }
export class Time {
  year: string = '' // 日期年份
  month: string = '' // 日期月份
  day: string = '' // 日期天数
  day_person: number = -1 // 排列于该周的第几天
  day_people: string = '' // 文字描述

  constructor(year: string, month: string, day: string, day_person: number, day_people: string) {
    this.year = year
    this.month = month
    this.day = day
    this.day_person = day_person
    this.day_people = day_people
  }

  // ==================== year ====================
  get getYear(): string {
    return this.year
  }

  set setYear(value: string) {
    this.year = value
  }

  // ==================== month ====================
  get getMonth(): string {
    return this.month
  }

  set setMonth(value: string) {
    this.month = value
  }

  // ==================== day ====================
  get getDay(): string {
    return this.day
  }

  set setDay(value: string) {
    this.day = value
  }

  // ==================== day_person ====================
  get getDayPerson(): number {
    return this.day_person
  }

  set setDayPerson(value: number) {
    this.day_person = value
  }

  // ==================== day_people ====================
  get getDayPeople(): string {
    return this.day_people
  }

  set setDayPeople(value: string) {
    this.day_people = value
  }
}