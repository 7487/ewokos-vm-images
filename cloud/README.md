# 在 Linux 云主机上运行 EwokOS

这套脚本在一台 Ubuntu 24.04 主机中用 QEMU 的 TCG 软件模拟运行 EwokOS。可使用 GitHub Codespaces 或已有的 EC2、Azure VM、阿里云 ECS Ubuntu 实例。建议主机至少有 2 个 vCPU、4 GiB 内存，每次运行一个镜像。ARM64 来宾使用 2 GiB 内存，x86-64 来宾使用 512 MiB。

## 准备环境

使用 Codespaces 时，从本仓库创建开发环境，等待开发容器安装 QEMU。个人账户的计算和存储用量计入 Codespaces 额度。[GitHub 开发容器说明](https://docs.github.com/en/codespaces/setting-up-your-project-for-codespaces/adding-a-dev-container-configuration/introduction-to-dev-containers) · [额度及计费](https://docs.github.com/en/billing/concepts/product-billing/github-codespaces)

在已有 Ubuntu 云主机上，通过 SSH 登录后执行：

```sh
git clone --branch v2026.12.05 --depth 1 https://github.com/7487/ewokos-vm-images.git
cd ewokos-vm-images
bash cloud/install-ubuntu.sh
```

## 运行一个镜像

在仓库根目录执行以下命令。将 `target` 设为 `arm64-console`、`arm64-desktop` 或 `x86_64-pc`。首次运行的下载命令按 v2026.12.05 发布清单校验 ZIP 和包内文件。下次直接执行最后一行，继续使用已保存的虚拟磁盘。

```sh
target=arm64-console
images="$HOME/ewokos-images"
bash cloud/fetch.sh "$target" "$images"
bash cloud/run.sh "$target" "$images"
```

串口用户和密码都是 `root`。登录后可以运行 `uname -a`、`ls /`。按 `Ctrl+A` 再按小写 `x` 退出 QEMU。

## 连接 ARM64 桌面

用 `arm64-desktop` 启动后，QEMU 通过宿主回环地址 `127.0.0.1:5901` 提供 VNC。镜像内使用默认密码。启动脚本关闭来宾外部网络访问并省略宿主文件共享，保留现有 SSH 安全组规则即可。

在个人电脑上打开另一个终端，建立通往已有云主机的隧道，将下列 SSH 目标替换为自己的登录地址：

```sh
ssh -N -L 127.0.0.1:5901:127.0.0.1:5901 ubuntu@your-cloud-host
```

使用 Codespaces 时，在个人电脑上登录 GitHub CLI 并执行：

```sh
gh codespace ports forward 5901:5901 --repo 7487/ewokos-vm-images
```

保持隧道运行，在个人电脑的 VNC 客户端连接主机 `127.0.0.1`、端口 `5901`。macOS 可执行 `open vnc://127.0.0.1:5901`。本配置只导出画面与键鼠输入。[GitHub CLI 端口转发](https://cli.github.com/manual/gh_codespace_ports_forward)

## 在 CI 中验证

在安装依赖并完成下载后，运行同一启动脚本的自动验收。测试使用一次性磁盘快照，通过串口登录并检查 `uname -a` 和 `ls /`。ARM64 桌面还会验证 VNC 的监听地址、协议握手及带启动器的 1280×720 画面，保存串口日志及桌面截图。

```sh
target=arm64-desktop
bash cloud/fetch.sh "$target" "$RUNNER_TEMP/images"
python3 cloud/smoke.py "$target" \
  --image-dir "$RUNNER_TEMP/images" --output "$RUNNER_TEMP/results/$target"
```

三个目标可分别在 GitHub Actions 的 `ubuntu-24.04` 作业中运行。
