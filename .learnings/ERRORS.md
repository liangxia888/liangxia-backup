# Errors

Command failures and integration errors.

---

## [ERR-20260611-001] zhangmenyin

**Logged**: 2026-06-11T16:31:00+08:00
**Priority**: high
**Status**: resolved
**Area**: backend

### Summary
掌门银登录会话过期

### Error
页面跳转到登录页面，需要重新登录

### Context
- 操作：访问技师管理页面
- 环境：长时间未操作后session过期

### Suggested Fix
在每次操作前检查是否需要重新登录

### Metadata
- Reproducible: yes
- Tags: zhangmenyin, login, session

---
