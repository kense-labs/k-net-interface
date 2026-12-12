# k-net-interface

K0409 · 网卡枚举 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

按网卡名枚举调用方提供的双栈 CIDR 快照，按 K3s 选址顺序取唯一 IPv4 与首个 IPv6 单播地址。另支持 Linux /proc/net/if_inet6 记录，接口启用状态由调用方提供。仅接收十六进制 IPv6 或独立点分 IPv4，映射 IPv6 前缀至少 96 位。未实现系统 IPv4 自动枚举、热插拔订阅或网卡命名空间切换。

## 使用与验证

在消费项目运行 `k add kense-labs/k-net-interface` 和 `k lock`，然后在源码中使用 `import net_interface;`。

[实现](net_interface.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

八类 IPv4、八类 IPv6 和五种网卡状态组合，再对六种内核前缀与四种记录场景、两种链路状态检查输出、错误和失败隔离。双栈 TCP 回环测试 1 字节读、超时、半关闭和 EOF。本机未在 Linux 上核对真实 proc 内容。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
