# 在 OpenStack 私有项目运行 EwokOS x86-64

此流程适用于提供 x86-64 libvirt/KVM 或 QEMU 计算节点的 OpenStack 云，使用项目私有的 Glance 整盘镜像。计算节点需要支持 `pc`（i440FX）、BIOS、第一块 IDE 硬盘及串口控制台。采用 q35-only 计算节点或只提供 VirtIO 根盘的云，需要先验证其他来宾驱动。管理员可在目标计算节点运行 `virsh domcapabilities --arch x86_64 --machine pc`，并检查 Nova 串口代理配置。[Nova 机型配置](https://docs.openstack.org/nova/latest/admin/hw-machine-type.html) · [Glance 镜像属性](https://docs.openstack.org/glance/latest/admin/useful-image-properties.html) · [Nova 串口控制台](https://docs.openstack.org/nova/latest/admin/remote-console-access.html)

## 校验与转换

从固定的 v2026.12.05 下载 `EwokOS-x86_64-pc.zip` 和 `SHA256SUMS`，放在 `release/`。准备 Bash、Python 3 和 QEMU 的 `qemu-img`，然后运行下列命令生成本地 qcow2。脚本校验发行包与内层 VDI 的 SHA-256，检查 qcow2 结构并逐扇区比对。请使用尚未存在的输出文件名。[v2026.12.05 下载页](https://github.com/7487/ewokos-vm-images/releases/tag/v2026.12.05)

```bash
bash import-openstack.sh prepare ./release ./ewokos-x86_64.qcow2
```

本机复验可使用下面的 QEMU 命令。`-snapshot` 使本次试用写入临时磁盘。串口登录账号和密码均为 `root`。

```bash
qemu-system-x86_64 -accel tcg -machine pc -smp 2 -m 512 \
  -drive file=ewokos-x86_64.qcow2,format=qcow2,if=ide,index=0,media=disk \
  -nic none -serial stdio -monitor none -display none -snapshot
```

## 导入 Glance 并试启动

使用已配置项目凭据的 OpenStack CLI 运行 `upload`。脚本再次从 release 文件生成 qcow2，显式创建 `private` 镜像，随后按 ID 回读属性与磁盘内容。相同项目重复执行会复核同一个 ID。脚本以项目 UUID 区分租户；请使用项目级凭据，并确保具备创建、查看和下载私有镜像的权限。标准输出为镜像 ID，可直接用于创建实例。若重试时回读字节有差异，请核对首次上传时使用的 QEMU 版本和 Glance 存储配置。[OpenStack 镜像命令](https://docs.openstack.org/python-openstackclient/latest/cli/command-objects/image/v2/index.html)

```bash
IMAGE_ID=$(bash import-openstack.sh upload ./release)
openstack image show "$IMAGE_ID"
```

选择目标云里的 x86-64 flavor。下面命令会在当前项目创建实例，示例使用镜像启动和本地根盘，建议 2 vCPU、512 MiB 或更多内存及至少 1 GiB 根盘。镜像内的 ext3 分区为 128 MiB。基础系统通过 COM1 交互，示例按 Compute API 2.37 的语法关闭实例网卡。[OpenStack 实例与控制台命令](https://docs.openstack.org/python-openstackclient/latest/cli/command-objects/compute/v2/index.html)

```bash
FLAVOR_ID='替换为本项目的 flavor ID'
openstack --os-compute-api-version 2.37 server create --wait \
  --image "$IMAGE_ID" --flavor "$FLAVOR_ID" --nic none ewokos-test
openstack console url show --serial ewokos-test
```

通过云平台支持的串口客户端连接 URL，以 `root` / `root` 登录。在来宾中执行 `uname -a` 和 `pwd`，预期分别得到 `Ewok micro-kernel OS, x86, V 0.01` 和 `/home/root`。确认体验结束后可用 `openstack server delete --wait ewokos-test` 释放实例。

## 本次验证范围

已在隔离的 Ubuntu 24.04 环境运行真实 Keystone 25.0.0、Glance 28.1.0 和 OpenStackClient 6.6.0。普通项目成员创建的镜像为 active/private，第二个项目查询结果为零；重复导入返回同一 ID。通过 Glance 下载后，QCOW2 与发行 VDI 逐扇区比对一致。回读盘另在 SeaBIOS 下从 IDE 启动，成功登录并执行了 `uname -a` 和 `ls /`。目标云的 Nova 调度和远程串口仍需在实际计算节点验证。[Glance 验收记录](../../evidence/openstack-glance.log) · [脱敏 API 记录](../../evidence/glance-api-access.log) · [回读盘启动记录](../../evidence/glance-readback-bios.log)

两款 ARM64 镜像都依赖独立的 `kernel8.img` 与 QEMU `virt` 的设备配置，桌面版还使用 `ramfb`。它们的根盘在本次发布中配合随包 QEMU 启动器使用；ARM64 OpenStack 实例尚未验证。
