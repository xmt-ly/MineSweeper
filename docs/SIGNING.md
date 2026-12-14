# 签名（Signing）约定

## 现状：仓库不含签名材料，CLI 构建产出未签名包

`build-profile.json5` 的 `app.signingConfigs` 为空，`products[0]`（`default`）**不引用任何
`signingConfig`**。因此从命令行构建（`assembleApp` / `assembleHap`）会跳过签名步骤，
产物为 `*-unsigned.hap` / `*-unsigned.app`，日志会出现
`Will skip sign ... No signingConfigs profile is configured` 警告。这是预期行为：
未签名包只能用于本机预览/模拟器调试，**不能**直接安装到真机或分发。

仓库里没有任何 `.cer` / `.p7b` / `.p12` 材料，本机也没有 DevEco 自动生成的签名配置
（`~/.ohos/config/` 不存在）。切勿把证书、密钥库或密码写进仓库（`.gitignore` 已屏蔽
`*.p12`、`*.pfx`、`*.cer`、`*.p7b`）。

## 要产出可安装的签名包，所有者需提供

1. 应用证书（`.cer`）
2. Provisioning Profile（`.p7b`），其 bundleName 必须与 `AppScope/app.json5` 的
   `cn.xiemaotai.minesweeper` 一致
3. 密钥库（`.p12`）及证书/密钥口令（口令只经 CI 秘密或本机 DevEco 界面输入，不入库、
   不入文档）

## 配置方式（二选一，材料均留在仓库外）

- **本机 DevEco 自动签名**：在 DevEco Studio 中打开工程，经
  File → Project Structure → Signing Configs 开启自动签名；DevEco 会把签名材料
  生成到 `~/.ohos/config/` 并在本机 `build-profile.json5` 的 `signingConfigs`
  中写入名为 `default` 的条目（material 路径指向仓库外），同时给 product 加回
  `"signingConfig": "default"`。该条目不要提交进仓库。
- **CI 签名**：由 CI 从秘密存储注入材料路径与口令，在构建前生成仅存在于 CI 环境的
  `signingConfigs` 条目，构建完成后清理；仓库内只保留上行约定说明。

补齐真实签名配置后，`assembleApp` 不再产出 `*-unsigned.*` 命名产物，警告随之消失。
