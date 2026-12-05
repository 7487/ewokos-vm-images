# EwokOS 虚拟机镜像

用 QEMU 体验 EwokOS 的微内核、串口 Shell 和图形桌面。这里是社区维护的镜像发行仓库。内核、驱动和应用来自 [MisaZhu/ewokos](https://github.com/MisaZhu/ewokos)。

**第一次体验选 ARM64 桌面版。** 想在终端研究启动流程，选 ARM64 精简版；想测试 PC 固件或接入 OpenStack 私有云，选 x86-64 PC 版。三个下载包各自包含完整的启动文件。[下载本次 Release](https://github.com/7487/ewokos-vm-images/releases/tag/v2026.12.05)

| 版本 | 适合谁 | 包内格式与启动方式 |
| --- | --- | --- |
| [下载 ARM64 桌面版](https://github.com/7487/ewokos-vm-images/releases/download/v2026.12.05/EwokOS-arm64-desktop.zip) | 第一次体验 EwokOS、学习窗口系统和桌面应用的人 | 单独内核 + 1 GiB QCOW2 根盘。4 核、2 GiB 内存，自动进入 1280×720 桌面 |
| [下载 ARM64 精简版](https://github.com/7487/ewokos-vm-images/releases/download/v2026.12.05/EwokOS-arm64-console.zip) | 研究微内核、串口调试或做无头 CI 的开发者 | 单独内核 + 128 MiB QCOW2 根盘。4 核、2 GiB 内存，直接在终端登录 |
| [下载 x86-64 PC 版](https://github.com/7487/ewokos-vm-images/releases/download/v2026.12.05/EwokOS-x86_64-pc.zip) | 研究 BIOS/UEFI 引导、需要可独立启动整盘或试验 Glance 的人 | 193 MiB VDI 整盘，连接 IDE 主盘。4 核、512 MiB 内存，使用 COM1 串口 |

表中容量指来宾看到的虚拟硬盘容量。下载包内附 SHA-256、启动器和许可证。公开桌面版采用重新绘制的图标、壁纸、可再分发字体与合成提示音。

![公开版实际启动画面](evidence/arm64-desktop.png)

## 在 Mac 上启动

1. 安装 QEMU。使用 Homebrew 的用户可执行 `brew install qemu`。
2. 点上表的下载链接，将 ZIP **完整解压**。在解压目录内双击 `启动.command`，或在该目录的终端运行 `./启动.command`。ARM64 的内核和根盘需要放在同一目录。
3. 桌面版自动进入 `misa` 会话，可从底部打开 `xfinder` 或 `xterm`。三版的串口均可用用户名 `root`、密码 `root` 登录。输入 `uname -a` 查看机器型号，输入 `ls /` 浏览根文件系统。

x86-64 默认为 SeaBIOS，运行 `./启动.command --uefi` 可改用 UEFI。启动器默认保存系统盘写入；临时体验时可加 `-snapshot`。退出时在启动终端按 Ctrl+A，松开后按小写 x。首次开机前可在解压目录运行 `shasum -a 256 -c SHA256SUMS`。

## 在 Ubuntu 和云主机上启动

下面的命令适用于有终端的 Ubuntu 24.04 主机，使用 QEMU 软件模拟，可以在 x86-64 主机运行 ARM64 来宾。将 `x86_64-pc` 换成 `arm64-console` 或 `arm64-desktop` 即可切换。云端桌面通过 SSH 隧道访问，仅监听宿主回环地址。

```bash
git clone --branch v2026.12.05 --depth 1 https://github.com/7487/ewokos-vm-images.git
cd ewokos-vm-images
sudo bash cloud/install-ubuntu.sh
family=x86_64-pc
bash cloud/fetch.sh "$family" "$HOME/ewokos-images"
bash cloud/run.sh "$family" "$HOME/ewokos-images"
```

| 平台 | 已提供的入口 | 验证范围 |
| --- | --- | --- |
| GitHub Actions / Codespaces | [Release 开机工作流](https://github.com/7487/ewokos-vm-images/actions/workflows/release-boot.yml) · [创建 Codespace](https://codespaces.new/7487/ewokos-vm-images) | [三个版本均在托管 Ubuntu 上通过](https://github.com/7487/ewokos-vm-images/actions/runs/47490174409)，包括登录与命令执行；桌面版另通过 VNC 与图标检查。Codespaces 共用启动器 |
| AWS EC2 | [CloudFormation 模板和使用步骤](docs/public-cloud.md#aws-ec2) | 在 Ubuntu EC2 实例内运行 QEMU。模板通过静态校验，AWS 租户实机验收待完成 |
| 阿里云 ECS / Azure VM | [Ubuntu cloud-init 配置和接入步骤](docs/public-cloud.md) | 使用厂商的实例初始化入口。配置通过 schema 校验，两个厂商的租户实机验收待完成 |
| OpenStack | [将 x86-64 导入 Glance](cloud/openstack/README.md) | 真实 Keystone/Glance 已通过私有导入、项目隔离、重复导入及[回读盘开机](evidence/glance-readback-bios.log)。Nova 租户实例调度待验证 |

已有 Ubuntu 主机可直接用上面的命令。新建付费主机前可先通过 Codespaces 或 Actions 尝试。[云端桌面连接方法](cloud/README.md) · [从私有镜像到云市场的验收目标](docs/public-cloud.md#原生镜像和上架目标)

## 来源与校验

本次镜像来自固定的 [EwokOS 74411057](https://github.com/MisaZhu/ewokos/tree/7441105728dba78de9139b28c0c96dacba706ad2) 和 [x86 硬件移植 843266fa](https://github.com/MisaZhu/ewokos.hardwares/tree/843266fad708814cf33d942c9b8a5913c54b7390/x86)。Release 同时提供 [对应构建源码](https://github.com/7487/ewokos-vm-images/releases/download/v2026.12.05/EwokOS-corresponding-source.tar.gz) 和 [发行附件 SHA-256](https://github.com/7487/ewokos-vm-images/releases/download/v2026.12.05/SHA256SUMS)。第三方组件分别适用包内所列许可。[第三方声明](notices/NOTICE.md) · [本地开机记录](evidence)
