# 触控板修复 · Movesxml VoodooI2C 3.1.1（Raptor/Alder Lake-P · macOS Tahoe）

本机 ASUS Zenbook UX3402VA（RPL-H，TPD0 = ASUE120C / PNP0C50，挂 I2C0 `8086:51e8`）触控板不工作的修复资料。

## 问题
- `VoodooI2CDeviceNub` 显示 `!registered`；TPD0 中断是 APIC IRQ 59。
- 根因：DSDT 的 `_CRS` 先 `If (OSYS < 0x07DC) Return (SBFI)` 提前返回旧式中断，整段无 GPIO(SBFG) 分支；XOSI 伪造未生效；多个 ACPI patch/SSDT 叠加。

## 方案
用 **Movesxml 版 VoodooI2C 3.1.1** 整套替换：当 `_CRS/_DSM` 取不到 I2C 时直接读设备作用域 `SBFB/SBFG`，以**轮询模式**驱动，不依赖 ACPI patch。

## 安装
1. 双击 `一键安装触控板.command`（输入管理员密码）——自动备份→替换 kext→改 config 的 Kernel.Add→`plutil -lint` 校验。
2. 重启。
3. 无效则双击 `rollback-touchpad.command` 还原。

kext 二进制（含 VoodooI2C/VoodooGPIO/VoodooInput/VoodooI2CServices + VoodooI2CHID）见本仓库 Release 附件 `VoodooI2C-3.1.1-RELEASE.zip`。

## 参考
- Movesxml/VoodooI2C: https://github.com/Movesxml/VoodooI2C/releases
- legion-pro5 trackpad.md: https://github.com/Ammarrrrrrr/legion-pro5-hackintosh/blob/main/docs/trackpad.md
