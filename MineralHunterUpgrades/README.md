# 矿物猎人拓展升级 · Mineral Hunter Upgrades

独立 UE4SS 4.0.0 模组。支持 Steam 1.0.7+ Build 27480323+。八条合作升级线，定向寻矿、候选比选、特殊货源与原版吊篮交付。

v1.1.0 的 22 种特殊货源沿用原有合作等级、勘探、活化和折扣规则。除饕餮与错时岩外，20 种可指定保底品质。保留当天线索、执照、冷却、每日和一次性购买限制。

[中文使用说明](docs/使用说明.md) · [English](docs/Guide-English.md) · [验证报告](docs/验证报告.md) · [Steam 创意工坊](https://steamcommunity.com/sharedfiles/filedetails/?id=3864530004) · [发布说明](docs/Workshop.md)

## 构建

在多模组仓库的本目录使用 PowerShell 7、Python 3.14、LLVM-MinGW x64 UCRT。独立源码包解压到空的子目录后，父目录的 .work 用于共享工具。准备至少 6 GB 临时空间。

    ./scripts/setup.ps1
    ./scripts/native.ps1 -Bin 'LLVM-MinGW 的 bin 目录' -Game '游戏根目录'

构建从指定安装读取原版模板，校验模板哈希，生成独立 DA_MHU_ContractsConfig，回读验证后打包。离线重建可复用本地工具与 -SkipAssets。构建不启动游戏或上传工坊。

## 维护

- core/rules.lua 集中保存费用、等级、线索及候选比较规则。勘探只改变样本数和部分小晶体的生成范围，不承诺最低重量。
- gameplay/cooperation.lua 使用独立设施标识保存等级，在管理器实例上配置货源与角色加成。
- generation/ore.lua 在每份临时订单上复制生成参数。orders/contracts.lua 按单颗比选，保留原生订单与种子，在该档猎人 TopicIndices 中按 MHU_ + 订单 GUID 记录条件及校验重量。交付复核失败可退款。
- tests/behavior.lua 和 tests/native_install.cpp 覆盖离线规则与安装器行为。实机探针、游戏副本、存档不随安装器分发。

## 版本兼容

最低要求为 Steam Build 27480323（1.0.7），最近验证至 27716229（1.0.8）。其他达到最低要求的 Build 可以继续安装，请先备份存档。遇到接口不兼容提示时，请停用相关功能并查看 UE4SS.log。旧版用户需运行本次安装器更新。此后游戏更新时，若功能正常，无需重装。
