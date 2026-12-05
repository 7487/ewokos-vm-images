# 在公有云运行 EwokOS

当前公有云方案使用一台 Ubuntu 24.04 主机，通过 QEMU TCG 启动 EwokOS。厂商侧仍可沿用原有 SSH 密钥、磁盘和实例管理方式，EwokOS 的内核与磁盘从 GitHub Release 获取。下面的模板由社区提供，创建实例会按厂商规则产生费用。已有 Ubuntu 云主机可直接使用[仓库首页的启动命令](../README.md)。

## AWS EC2

1. 在 CloudFormation 控制台创建堆栈，上传 [ubuntu-lab.yaml](../cloud/aws/ubuntu-lab.yaml)。模板默认创建一台 t3.large，使用区域内 Canonical Ubuntu 24.04 amd64 的 SSM 公共 AMI 参数。
2. 选择同一 VPC 中已有的子网和安全组，再选已有 SSH 密钥。实例需要能出站访问 Ubuntu 软件源和 GitHub；安全组应仅允许可信来源 SSH，桌面通过 SSH 隧道使用。
3. 从堆栈 Outputs 获取实例 ID 或内网地址，沿该子网已有的 SSH 路径以 ubuntu 登录。运行下方命令。体验结束后删除本次堆栈，核对实例及附属资源已释放。

模板已通过 cfn-lint。该仓库的 Ubuntu 工作流验证同一套包下载、校验和来宾启动脚本，EC2 租户中的部署尚待验证。[AWS 实例用户数据](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/user-data.html) · [Ubuntu AMI 查询方法](https://documentation.ubuntu.com/aws/aws-how-to/instances/find-ubuntu-images/)

## 阿里云 ECS 和 Azure VM

在有 cloud-init 的 Ubuntu 24.04 实例首次启动时传入 [cloud-init.yaml](../cloud/cloud-init.yaml)。阿里云 ECS 使用实例「自定义数据 / User Data」；Azure VM 的创建表单使用「Custom data」，Azure CLI 创建时附加 `--custom-data cloud/cloud-init.yaml`。建议 2 vCPU、4 GiB 或以上，保留 SSH 与出站下载路径。[阿里云 ECS 用户数据](https://www.alibabacloud.com/help/en/ecs/user-guide/customize-the-initialization-configuration-for-an-instance) · [Azure Custom Data](https://learn.microsoft.com/en-us/azure/virtual-machines/custom-data)

### 登录 Ubuntu 后

初始化会下载版本固定的启动脚本，安装 QEMU 并校验 x86-64 镜像。使用自己的宿主账号复制一份可写工作盘。下列复制命令用于首次启动，后续直接运行最后一行即可。

```bash
cloud-init status --wait
mkdir -p "$HOME/ewokos-images"
cp -R /opt/ewokos-lab-images/EwokOS-x86_64-pc "$HOME/ewokos-images/"
cd /opt/ewokos-lab
bash cloud/run.sh x86_64-pc "$HOME/ewokos-images"
```

从同一目录执行 `bash cloud/fetch.sh arm64-desktop "$HOME/ewokos-images"` 可下载桌面版，再用 `bash cloud/run.sh arm64-desktop "$HOME/ewokos-images"` 启动。来宾串口账号和密码都是 `root`。诊断宿主初始化可查看 `/var/log/cloud-init-output.log`。[VNC 与 SSH 隧道](../cloud/README.md)

## 原生镜像和上架目标

| 里程碑 | 验收条件 |
| --- | --- |
| 社区发行 | 使用固定源码和版本标签，Release 能下载镜像及对应源码；从下载件完成摘要校验、来宾登录和桌面检查 |
| OpenStack 原生来宾 | 项目私有镜像导入、跨项目隔离与回读已经通过 [Glance 验证](../evidence/openstack-glance.log)。下一步在实际 Nova 计算节点完成调度、串口登录、停机重启及磁盘持久化测试 |
| 公有云原生设备 | 按目标平台实现并验证磁盘和网络驱动、启动固件、DHCP、首次启动密钥注入及独立实例凭据；ARM64 还需支持脱离外置内核的整盘引导 |
| 厂商发布 | 按具体厂商的导入条件取得测试资格，在真实租户跑通创建、重启、网络、扩盘与升级，再提交镜像目录或市场审核 |

AWS VM Import/Export 的受支持 OS 列表未列 EwokOS；Azure Linux 镜像有 Hyper-V 存储驱动和预配要求；阿里云 Linux 自定义镜像有 VirtIO 和初始化要求。EwokOS 使用独立微内核。现阶段公开交付的是 QEMU 镜像及云宿主接入工具，原生 AMI、Azure Compute Gallery 镜像和阿里云市场镜像仍属于后续适配目标。[AWS 导入要求](https://docs.aws.amazon.com/vm-import/latest/userguide/prerequisites.html) · [Azure 镜像准备要求](https://learn.microsoft.com/en-us/azure/virtual-machines/linux/create-upload-generic) · [阿里云自定义镜像要求](https://www.alibabacloud.com/help/en/ecs/user-guide/import-an-image)
