# 地渊珠宝匠 · Abyssal Lapidary Mods

项目沿用同一 Git 历史。每个 Mod 拥有独立的源码、构建缓存、版本、安装清单和发行目录。根目录 .work 仅用于本机开发，存放共享工具和隔离测试环境。

| 项目 | 开发与测试 | 发布 |
|---|---|---|
| [更多嗜好品·地渊茗百道](AbyssalTeaCollection/README.md) | [原生构建](AbyssalTeaCollection/scripts/native.ps1) · [报告](AbyssalTeaCollection/docs/验证报告.md) | v1.4.0 · [工坊 3862353251](https://steamcommunity.com/sharedfiles/filedetails/?id=3862353251) |
| [破碎机拓展升级](BetterCrusher/README.md) | [原生构建](BetterCrusher/scripts/native.ps1) · [报告](BetterCrusher/docs/验证报告.md) | v1.0.4 · [工坊 3864343724](https://steamcommunity.com/sharedfiles/filedetails/?id=3864343724) |
| [矿物猎人拓展升级](MineralHunterUpgrades/README.md) | [原生构建](MineralHunterUpgrades/scripts/native.ps1) · [报告](MineralHunterUpgrades/docs/验证报告.md) | v1.1.0 · [工坊 3864530004](https://steamcommunity.com/sharedfiles/filedetails/?id=3864530004) |

## 本地构建

从仓库根目录使用 PowerShell 7。首次执行任一项目的 setup.ps1 准备共享依赖。LLVM-MinGW 使用各自 README 指定的 -Bin 参数。发布目录不进入 Git。

    pwsh -File .\AbyssalTeaCollection\scripts\native.ps1
    pwsh -File .\BetterCrusher\scripts\native.ps1
    pwsh -File .\MineralHunterUpgrades\scripts\native.ps1

本地构建会重新生成该版本的发行包，重建已上架版本前先备份原包。三个项目都不会自动上传工坊。
