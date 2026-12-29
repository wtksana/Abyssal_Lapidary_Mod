# 破碎机拓展升级 · Crusher Upgrades

v1.0.4 面向 Steam Build 27480323+。新增六次升级，沿用原版设施存档和费用系统。运行时仅需 UE4SS 4.0.0。

[使用说明](docs/使用说明.md) · [English guide](docs/Guide-English.md) · [实机报告](docs/验证报告.md) · [工坊介绍](docs/Workshop.md)

## 开发与构建

进入本目录，在 Windows x64 使用 PowerShell 7、Python 3.14 和 LLVM-MinGW UCRT x86_64（本次使用 20261215）。首次运行 setup.ps1 需要联网，将 retoc 0.1.5、官方 UE4SS 和 Python 依赖放在上一级共享的 .work 下。准备约 6 GB 临时空间。

    .\scripts\setup.ps1
    .\scripts\native.ps1 -Bin 'C:\Tools\llvm-mingw\bin' -Game 'C:\Programs\Steam\steamapps\common\Abyssal Lapidary'

构建从已安装的游戏中读取升级模板，核对模板哈希，生成独立 IoStore 包并反向读取校验。已有本版本缓存可加 -SkipAssets。脚本运行 Lua、原生安装器测试和 EXE 内嵌资源校验，产物位于 dist/v1.0.4/。不启动游戏或上传工坊。自绘图标已包含在源码中，运行 python scripts/art.py 可重新生成图标和封面，需 Pillow 和 Windows 字体。

## 代码

- scripts/assets.py 维护六项数值和模板格式。原有等级按字节保留，新资源名为 HouseUpgradeUnit_BetterCrusher。
- gameplay/upgrade.lua 识别原版软引用，仅替换当前升级管理对象上的破碎机配置。原版负责增加等级、扣费、时间、产出取整与存档。
- gameplay/protection.lua 在原生 ResolveOreCrusherEffects 返回时按等级写入两项伤害参数。加工过程由游戏执行，脚本不遍历或改写成品。
- management/rollback.lua 检查当前存档、工作状态、装入物和待收结果，核对回退后等级。ui 目录提供双语管理、效果说明和状态提示。
- tests/verify_runtime.py 可在开发机用隔离实机日志重新验证数值。原始日志和测试存档不随源码分发。

[UE4SS 4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0) 的许可证随加载器安装。[retoc 0.1.5](https://github.com/trumank/retoc/releases/tag/v0.1.5) 只用于构建。

## 版本兼容

最低要求为 Steam Build 27480323（1.0.7），最近验证至 27716229（1.0.8）。其他达到最低要求的 Build 可以继续安装，请先备份存档。遇到接口不兼容提示时，请停用相关功能并查看 UE4SS.log。旧版用户需运行本次安装器更新。此后游戏更新时，若功能正常，无需重装。
