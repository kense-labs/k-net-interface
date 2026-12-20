# k-net-interface

K0409 · 网卡枚举 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

解析接口地址快照与 Linux /proc/net/if_inet6 选出单播节点地址，并新增面向 kube-router/v2 的 Kubernetes NetworkPolicy IPv4 CIDR、except 排除、协议与端口范围求值。

## 架构与安装

根门面 [`net_interface.k`](net_interface.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import net_interface;`：

```sh
k add kense-labs/k-net-interface --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](net_interface.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：保留原 368 项网卡地址与 if_inet6 判据，新增 64 项 NetworkPolicy 选择器默认拒绝、ipBlock.cidr、ipBlock.except、协议与端口范围组合，共 432 项。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
