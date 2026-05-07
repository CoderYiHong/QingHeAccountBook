# HarmonyOS 个人账单管理系统

## 1. 项目简介

本项目是一款基于 HarmonyOS ArkTS 和 ArkUI 开发的个人账单管理应用，面向日常收支记录、账单查询和消费分析场景。系统支持新增账单、日历查看、账单管理、统计报告和操作日志等功能，数据保存在本地关系型数据库中，适合作为毕业设计项目进行功能展示和说明。

## 2. 项目结构

- `product/entry/src/main/ets/pages/Index.ets`  
  应用主页面，负责底部 Tab、侧边栏导航和页面入口组织。

- `common/uicomponent/src/main/ets/MyCalendar.ets`  
  日历页面，支持按日期查看账单明细，并展示每日收入和支出。

- `common/uicomponent/src/main/ets/MyDocPlaintextAndPencil.ets`  
  新增账单页面，负责录入收入或支出账单。

- `common/uicomponent/src/main/ets/MyForm.ets`  
  报告页面，展示收支概览、消费画像、收支趋势和收支比例。

- `common/uicomponent/src/main/ets/BillManagement.ets`  
  账单管理页面，支持账单筛选、编辑、删除和删除确认。

- `common/uicomponent/src/main/ets/OperationLog.ets`  
  操作日志页面，展示新增、修改、删除账单产生的日志记录。

- `feature/BillFeature/src/main/ets/BillFeature`  
  账单业务模块，包含 Model、Controller、Service、Mapper 等分层代码。

- `common/utils/src/main/ets/sql`  
  数据库初始化和建表 SQL。

## 3. 当前功能

### 3.1 账单功能

- 新增收入或支出账单
- 修改账单
- 删除账单
- 按类型、分类、时间和关键字筛选账单
- 查看每日账单明细

### 3.2 报告功能

- 查看收入、支出和结余
- 查看消费分类统计
- 查看收入和支出趋势
- 查看收支比例

### 3.3 日志功能

- 新增账单时写入操作日志
- 修改账单时写入操作日志
- 删除账单时写入操作日志
- 支持查看最近操作记录

### 3.4 跨页面刷新

系统使用 `emitter` 事件通知机制同步刷新页面数据。账单新增、修改、删除成功后，会触发刷新事件，使日历页、账单管理页、报告页和操作日志页保持数据一致。

## 4. 技术说明

- 开发语言：ArkTS
- UI 框架：ArkUI
- 数据存储：HarmonyOS relationalStore
- 架构分层：Controller -> Service -> Mapper(DAO)
- 模块结构：entry 主模块 + common 公共模块 + feature 业务模块

## 5. 数据库设计

### `transactions`

账单主表，用于保存账单类型、金额、分类、账户、交易日期、标题、备注、创建时间和更新时间等信息。

### `operation_logs`

操作日志表，用于保存日志类型、日志描述、关联账单 ID、扩展信息和创建时间等信息。

## 6. 毕业设计说明

本系统围绕个人记账场景设计，实现了账单录入、账单管理、日历查询、数据统计和日志追踪等核心功能。项目采用模块化和分层架构，界面展示、业务处理和数据访问职责清晰，便于维护和扩展。系统数据存储在本地数据库中，能够满足用户日常收支记录和消费分析的基本需求。

## 7. 后续优化方向

- 优化报告页统计口径和空数据展示
- 优化日历页每日金额展示效果
- 增加账单导出能力
- 增加操作日志筛选能力
- 增加更完整的异常提示和测试用例
