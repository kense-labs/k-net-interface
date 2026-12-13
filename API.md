# 网卡枚举接口草案

建议导入名为 `net_interface`。以下为讨论用伪签名，未承诺 K ABI。

```text
list_addresses(input, options) -> Result
interface_diagnostic(error) -> Diagnostic
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 地址或网络事件，首个夹具使用「为网卡枚举构造最小有效地址或网络事件，调用 list_addresses。对照组覆盖回环端点、IPv6 和断开事件」 |
| 成功 | 返回规范地址或连接状态，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。非法地址和超时不得无限等待 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |

## Kubernetes NetworkPolicy 规则求值（github.com/cloudnativelabs/kube-router/v2）

- `netpol_ip_in_cidr(ip, cidr)`：严格校验并判断 IPv4 地址是否落入给定 CIDR 网段。
- `netpol_eval(selected, rules, src_ip, proto, dst_port)`：未命中选择器时默认放行；命中选择器时默认拒绝，仅当存在规则同时匹配协议、端口范围及 `ipBlock.cidr` 且不命中 `ipBlock.except` 排除网段时放行。
