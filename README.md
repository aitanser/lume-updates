# lume-updates

Lume 桌面美化套件优化版的**发布数据源**。客户端通过它检查新版本，用户从这里下载绿色版与安装引导。

发布主体为个人账号 `aitanser`，与生态商店 `starsea-market` 相互独立：商店分发各项目的小应用与模块，本库只承载 Lume 优化版的版本线。

## 目录

| 文件 | 作用 |
|---|---|
| `updates.json` | 客户端唯一读取的清单 |
| `tools/publish.ps1` | 从发布产物生成清单（算 sha256 与大小） |

包本体不进仓库，放 GitHub Releases：仓库单文件上限 100 MB，便携包已经贴着这个数。

## 客户端读取的三条地址

按顺序尝试，第一个成功即用：

```
https://cdn.jsdelivr.net/gh/aitanser/lume-updates@main/updates.json
https://ghproxy.net/https://raw.githubusercontent.com/aitanser/lume-updates/main/updates.json
https://raw.githubusercontent.com/aitanser/lume-updates/main/updates.json
```

只用第一条在国内经常超时；三条全失败才应报「检查失败」。

## 发布一版

1. 构建并打包：`build.bat portable`，产物在 `build-artifacts\Lume-<版本>-portable.zip`
2. 生成清单：

```powershell
.\tools\publish.ps1 -Version 1.1.7-lume.1 `
                    -Package <包路径> `
                    -Owner aitanser -Repo lume-updates `
                    -Notes "本次改了什么"
```

3. 把包传到 GitHub Releases，tag 用 `v<版本>`（与清单里的 `downloadUrl` 必须一致）
4. 提交 `updates.json`

## 清单字段

与上游 LumeDesktop 的 `updates.json` 同名，客户端解析不需要为「官方源」和「自有源」写两套：

| 字段 | 含义 |
|---|---|
| `version` | 完整版本，含本地修订，例如 `1.1.7-lume.1` |
| `downloadUrl` | 包的直链 |
| `sha256` | 包的 SHA-256，客户端下载后校验 |
| `size` | 字节数 |
| `notes` | 一句话更新说明，可选 |
| `published` | 发布时间（ISO 8601），可选 |

## 两条硬规则

1. **`sha256` 必须是真实哈希**。留空或填错会让客户端拒绝安装——这是刻意的，宁可不让装，也不能装来路不明的文件。
2. **清单里只放我们自己的版本**。本项目是「跟随上游」的优化版：上游发新版时我们适配后重新发一版，绝不把官方安装包的地址写进来，否则用户一升级就回到原版，全部优化丢失。
