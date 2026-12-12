# 有限域契约验证

- 实现提交 `b7674fd87d0a2ed13db89c73c9d9811ae80c7462`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为按网卡名枚举调用方提供的双栈 CIDR 快照，按 K3s 选址顺序取唯一 IPv4 与首个 IPv6 单播地址。另支持 Linux /proc/net/if_inet6 记录，接口启用状态由调用方提供。仅接收十六进制 IPv6 或独立点分 IPv4，映射 IPv6 前缀至少 96 位。未实现系统 IPv4 自动枚举、热插拔订阅或网卡命名空间切换。
- [独立判据及枚举](model.k) 生成 368 个观察值，期望为真的有 90 个，为假的有 278 个。
- 输入边界为八类 IPv4、八类 IPv6 和五种网卡状态组合，再对六种内核前缀与四种记录场景、两种链路状态检查输出、错误和失败隔离。双栈 TCP 回环测试 1 字节读、超时、半关闭和 EOF。本机未在 Linux 上核对真实 proc 内容。
- 契约文件 SHA-256 为 `77a5dcd42e4f0e80288ba3fb83d421ae828fe3d0e3aa3a8c29e212a604913097`。

## 结果

```text
states: 735 generated, 368 distinct, 0 left on queue, depth 2
actions (times enabled): Done=367 Evaluate=367
VERDICT: PASS
states: 737 generated, 369 distinct, 0 left on queue, depth 2
actions (times enabled): Done=368 Evaluate=368
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `if v4.len != 0 { return 4; }` 改为 `if v4.len == 0 { return 4; }` 后，第 0 号观察值出现反例。预期 1，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
