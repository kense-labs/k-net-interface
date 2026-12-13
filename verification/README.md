# 有限域契约验证

- 实现提交 `b5b180b19f0d7c9d9fca5904838bc8319db465e5`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为解析接口地址快照与 Linux /proc/net/if_inet6 选出单播节点地址，并新增面向 kube-router/v2 的 Kubernetes NetworkPolicy IPv4 CIDR、except 排除、协议与端口范围求值。
- [独立判据及枚举](model.k) 生成 432 个观察值，期望为真的有 124 个，为假的有 308 个。
- 输入边界为保留原 368 项网卡地址与 if_inet6 判据，新增 64 项 NetworkPolicy 选择器默认拒绝、ipBlock.cidr、ipBlock.except、协议与端口范围组合，共 432 项。
- 契约文件 SHA-256 为 `e4a99a25c97c7b862f1a18c26334f1bba336282cba31d61c0c1ab30ae55ade6b`。

## 结果

```text
states: 863 generated, 432 distinct, 0 left on queue, depth 2
actions (times enabled): Done=431 Evaluate=431
VERDICT: PASS
states: 865 generated, 433 distinct, 0 left on queue, depth 2
actions (times enabled): Done=432 Evaluate=432
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `        if r.except_cidr.len > 0 && netpol_ip_in_cidr(src_ip, r.except_cidr[..]) { continue; }` 改为 `        if false && r.except_cidr.len > 0 && netpol_ip_in_cidr(src_ip, r.except_cidr[..]) { continue; }` 后，第 408 号观察值出现反例。预期 0，实际 1，后置条件 1。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
