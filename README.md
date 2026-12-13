# k-net-interface

K0409 · 网卡枚举 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

解析接口地址快照与 Linux /proc/net/if_inet6 选出单播节点地址，并新增面向 kube-router/v2 的 Kubernetes NetworkPolicy IPv4 CIDR、except 排除、协议与端口范围求值。

## 使用与验证

在消费项目运行 `k add kense-labs/k-net-interface` 和 `k lock`，然后在源码中使用 `import net_interface;`。

[实现](net_interface.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

保留原 368 项网卡地址与 if_inet6 判据，新增 64 项 NetworkPolicy 选择器默认拒绝、ipBlock.cidr、ipBlock.except、协议与端口范围组合，共 432 项。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
