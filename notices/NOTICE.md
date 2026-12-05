# EwokOS 虚拟机镜像的版权与来源

本声明适用于本次发布的 ARM64 串口版、ARM64 桌面版和 x86-64 PC 串口版。感谢 Misa.Z 与 EwokOS 贡献者。主库与 x86 板级源码分别取自提交 [74411057](https://github.com/MisaZhu/ewokos/tree/7441105728dba78de9139b28c0c96dacba706ad2) 和 [843266fa](https://github.com/MisaZhu/ewokos.hardwares/tree/843266fad708814cf33d942c9b8a5913c54b7390)。这些项目根目录的 Apache License 2.0 见 EwokOS-Apache-2.0.txt 与 x86-hardware-LICENSE。单独注明许可的作品保留各自条款。本发行由社区独立构建。

## 串口版与桌面版共用组件

* 来宾程序 `/bin/vi` 源自 Sterling Huxley 的 tiny vi 和后续贡献者。其 vi.c 注明 GPL-2.0-or-later，vi.h 注明 GPL-3.0-or-later。本次依 GPLv3 分发此程序与其链接组合。对应源码、板级配置、编译及重链接所需的构建资料在同一 Release 的源码附件，可与镜像同样下载。接收者可修改、重新编译和运行修改版。
* `/bin/rx` 的 XMODEM/CRC 部分版权归 Georges Menie (2001–2010)，BSD 风格的条款与免责声明见 Source-file-notices.txt。OpenLibm 包含 Julia、FreeBSD msun、OpenBSD、FDLIBM 等贡献，授权与出处见 OpenLibm.md。zlib 来自 Jean-loup Gailly 和 Mark Adler，见 zlib.txt。
* ARM64 使用 xPack GNU AArch64 Embedded GCC 14.2.1 与配套头文件编译。来宾链接使用 EwokOS 的 libewoksys、libgloss 和 libc 封装。x86-64 配方还使用 GCC 的 libgcc。编译器与 QEMU 均由宿主提供；随运行时可能适用的 GNU GCC Runtime Library Exception 3.1、新库与 libgloss 的多作者声明在 GCC-Runtime-Exception-3.1.txt、newlib.txt、libgloss.txt。

## x86-64 控制台点阵字体

“Ubuntu Mono derivative EwokOS PC Console Bitmap” 基于 Ubuntu Mono Bold，Copyright 2011 Canonical Ltd.，字体设计为 Dalton Maag Ltd.。x86 板级内核与 vgacond 的两个 fb_font.h 内嵌由上游栅格化的 95 个 ASCII 字形（8×16 像素）。该点阵沿用 Ubuntu Font Licence 1.0，原文见 Ubuntu-Font-Licence-1.0.txt。[Canonical 许可说明](https://canonical.com/legal/font-licence)

## 桌面图形、字体与网络

* Portions of this software are copyright © 1996–2023 The FreeType Project (www.freetype.org). All rights reserved. 随附 FreeType-FTL.txt。This software is based in part on the work of the Independent JPEG Group. JPEG 组件也包含 libjpeg-turbo 贡献，完整条件见 JPEG-LICENSE.md 和 JPEG-README.ijg。libpng 的版权、免责声明及条件见 libpng.txt。
* GIFLIB 中包含 Gershon Elber、Eric S. Raymond 等贡献者的 MIT 许可代码，见 GIFLIB-MIT.txt。PlutoSVG 与 PlutoVG 作者为 Samuel Ugochukwu 等，见 PlutoSVG-MIT.txt、PlutoVG-MIT.txt。其 FreeType 派生代码适用 FTL；stb 的有关部分依其公有领域备选许可提供。Xiph.Org Foundation 的 libogg、libvorbis 适用 BSD 条款，见 Ogg-BSD.txt、Vorbis-BSD.txt。minimp3 的作者通过 CC0 1.0 将其作品贡献给公有领域，见 CC0-1.0.txt。
* NetBSD 的 curses/terminfo、其他 BSD/MIT 来源的文件版权与免责声明见 Source-file-notices.txt。此文件收集了上游源码中的版权声明并按相同内容去重，同一声明可适用于多个源文件。
* 桌面包中的网络程序含 wolfSSL/wolfCrypt GPLv3 代码，以及套接字代码中源于 GNU C Library 的 LGPL-2.1-or-later 片段（例如 inet_ntoa）。见 GNU-GPL-3.0.txt、wolfSSL-licensing.txt 与 GNU-LGPL-2.1.txt。对应的应用程序和库源码随同一 Release 提供，以便修改、调试并重新链接。
* 保留 Martian Mono、Noto Sans SC SemiBold、Courier Prime 三份未修改的 OFL 1.1 字体。其版权、保留名称及完整字体许可见 Fonts-OFL-1.1.txt。字体设置中的旧名称仅为来宾应用兼容别名，指向 Courier Prime。默认桌面分辨率调整为 1280×720。
* 发布版中的光标、图标、启动图形、壁纸、演示图形替代资源和提示音由本次打包脚本生成，按 Apache-2.0 分发。源码附件提供 prepare-desktop-assets.py 与 asset-dimensions.json。原仓库中的示例图书、录音、测试图像和精灵图集已移除。发布版清空无线配置、移除预置 SSH 主机私钥并关闭 SSH/Telnet 登录服务的自动启动。

一个包中未装入的组件不参与该包的实际运行。各项权利与免责声明以随附原文为准。
