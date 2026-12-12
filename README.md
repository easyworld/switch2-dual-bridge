# Switch 2 Dual Bridge

用 Windows 电脑通过 Wi-Fi 控制 ESP32-S3，同时为 Switch 2 提供 USB 键盘和手柄。

![手柄界面](docs/images/controller.jpg)

## 安装客户端

准备一块 ESP32-S3（16 MB Flash）。已刷入 `dual-1.3.0` 或更高版本固件的开发板可直接安装客户端。新板请先完成[固件安装](#固件安装)。

客户端需要 Python 3.12 或 3.13（含 Tkinter）。如果尚未安装 Python，可在 PowerShell 中执行以下命令，安装后重新打开终端。

```powershell
winget install --id Python.Python.3.13 -e --scope user
```

在项目根目录打开 PowerShell，创建客户端配置。

```powershell
if (!(Test-Path client-config.json)) { Copy-Item client-config.example.json client-config.json }
```

编辑 `client-config.json`，将 `url` 设为开发板地址（热点默认 `http://192.168.4.1`），将 `api_key` 设为固件中 `API_KEY` 的值。

## 连接与启动

1. 在 Switch 2 上开启 Pro 手柄有线通信，用数据线将开发板的原生 USB 口接到底座 USB-A 口。
2. 让电脑和开发板连接同一可信局域网，或让电脑连接开发板热点。
3. 双击 **`start-dual.cmd`**，点击“连接 / 查询”，等待键盘和手柄就绪。

按电脑上的 **Esc** 停止输入并释放全部按键。启动失败时查看 `remote-errors.log`。

## 手柄

点击手柄区域后按图中标注的键，或用鼠标按住对应按钮。支持组合键和双摇杆。“按钮长按连发”仅对按钮生效。

要改键，进入“编辑模式”，点击手柄部位，按下新键，再点击“保存映射”。每个电脑键只能绑定一个部位。

| 手柄 | 默认键位 |
|---|---|
| A / B / X / Y | J / K / U / I |
| L / R / ZL / ZR | Q / E / Z / C |
| 十字键上 / 下 / 左 / 右 | W / S / A / D |
| 左摇杆 | 方向键 |
| 右摇杆上 / 下 / 左 / 右 | 8 / 2 / 4 / 6 |
| L3 / R3 | F / G |
| − / ＋ / HOME / 截图 | - / = / H / P |
| 回中 / L+R | Space / Enter |

## 键盘与文本

![键盘与文本输入界面](docs/images/keyboard.jpg)

- **104 键键盘**采用美式布局，点击直接发送到主机。组合键先选 Ctrl、Shift、Alt 或 Win，再点目标键。弹窗里的 Esc 会发送给主机。
- **文本输入**支持 US/JIS 布局，每次最多 16384 个 ASCII 字符，含 Tab 和换行。漏字时可调大按键间隔。
- **SmileBASIC** 仅在空白程序编辑区启用“逐行输入”。程序需在主机上另行保存。

## 固件安装

### 1. 安装公共开发环境

在 Windows x64 上预留数 GB 磁盘空间，在项目根目录打开 PowerShell。首次安装需要联网。未安装 uv 时，请确保 WinGet 可用。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1
```

如果下载 Python 包失败，可改用清华镜像重试。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1 -PythonIndex https://pypi.tuna.tsinghua.edu.cn/simple
```

重新打开 PowerShell，检查当前用户的共享工具。确认 `esp32:esp32` 的 **Installed** 列为 **3.3.7**，esptool 为 **5.x**。如果已安装其他版本的 ESP32 Core，脚本会停止，切换前请先确认其他项目的版本要求。

```powershell
arduino-cli version
arduino-cli core list
esptool version
```

### 2. 配置固件

在项目根目录执行以下命令，仅创建缺少的配置文件。

```powershell
if (!(Test-Path firmware/Switch2Dual/secrets.h)) { Copy-Item firmware/Switch2Dual/secrets.example.h firmware/Switch2Dual/secrets.h }
if (!(Test-Path firmware/Switch2Dual/WakeConfig.h)) { Copy-Item firmware/Switch2Dual/WakeConfig.example.h firmware/Switch2Dual/WakeConfig.h }
```

- 在 `secrets.h` 中设置热点名称 `AP_SSID`、至少 8 位的密码 `AP_PASSWORD` 和随机密钥 `API_KEY`。
- 在 `WakeConfig.h` 中填写已配对手柄的蓝牙地址和 31 字节原始广播数据。无需 BLE 唤醒时保留模板值。

### 3. 编译

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
```

编译成功后，`binaries/` 中会生成四个文件。固件包含密钥，请勿公开分发。

### 4. 刷写

将开发板原生 USB 口接到电脑。按住 BOOT，短按 RESET/EN，再松开 BOOT。在设备管理器中确认串口号，将下方的 `COM11` 换成实际串口，读取目标板 MAC。

```powershell
esptool --chip esp32s3 --port COM11 --after no-reset read-mac
```

确认目标板后，替换示例串口和 MAC 再刷写。MAC 不匹配时脚本会拒绝写入。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\flash.ps1 -Port COM11 -ExpectedMac 'AA:BB:CC:DD:EE:FF'
```

刷写后若仍在下载模式，按一次 RESET/EN。接下来[配置客户端](#安装客户端)并连接主机。

[HTTP 与实时输入协议](docs/protocol.md) · [手柄描述符许可](firmware/Switch2Dual/SwitchDescriptor.h) · [TinyUSB 许可](TINYUSB-LICENSE.txt)
