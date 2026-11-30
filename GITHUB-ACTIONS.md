# 用 GitHub Actions 编译 OrangeFox R12（clover）

这台机器直连不了 GitHub/GitLab，但 GitHub 的 runner 可以。整套源码 45GB、构建 1~2 小时，
标准 runner 的 4 vCPU / 16GB / 84GB 盘够用（先用 slimhub 清出 60~80GB）。

工作流已经写好：`.github/workflows/build-orangefox.yml`。

---

## 它做了什么

1. `slimhub_actions` 清掉 runner 上预装的 Android SDK、.NET、Haskell、CodeQL 等，腾出磁盘；
2. 装 AOSP 12.1 需要的依赖 + OpenJDK 11；
3. `orangefox_sync.sh --branch 12.1`（脚本内部已经是 `repo init --depth=1`）；
4. clone `pix106/android_device_xiaomi_clover` 的 `twrp-12.1-4.19-dynamic`；
5. 放入 `overlay/fox_clover.mk`、`overlay/vendorsetup.sh`，并让 `twrp_clover.mk` inherit 它；
6. `git am -3` 打两个补丁，冲突时自动退回 `patch --fuzz=3`；
7. `lunch twrp_clover-eng && mka adbd recoveryimage -j4`；
8. 产物传到 Artifact（30 天）和 Release（永久）。

---

## 怎么用

### 1. 建一个 GitHub 仓库

建议 **public**：public 仓库的 Actions 分钟数免费；private 每月 2000 分钟，
一次构建约 60~120 分钟，够跑十几次。

### 2. 把这个目录推到仓库根目录

```bash
cd "/run/media/mmckb/机械2/OrangeFox"
git init -b main
git add .                 # .github 是隐藏目录，git add . 会带上
git commit -m "OrangeFox R12 clover builder"
git remote add origin git@github.com:<你的用户名>/orangefox-clover.git
git push -u origin main
```

只有几百 KB，不涉及 45GB 源码；用 SSH 或网页上传都行。

> 不想用命令行：在 GitHub 网页建仓库 → “uploading an existing file” 把
> `overlay/`、`patches/`、`scripts/`、`README.md` 拖进去；
> 再 “Add file → Create new file”，文件名填 `.github/workflows/build-orangefox.yml`，把内容粘进去。

### 3. 跑

仓库 → **Actions** → 左侧 **Build OrangeFox R12 (clover)** → **Run workflow** → 绿色按钮。

- 大约 10~20 分钟同步，60~120 分钟编译；
- 跑完在 **Releases** 里下载 `OrangeFox-*.img` / `.zip`，或在该次 run 的 **Artifacts** 里下载。

---

## 注意事项

- **磁盘**：标准 runner 初始只有 14~22GB 空闲，必须保留 `slimhub` 这一步；去掉它必定
  `No space left on device`。源码是 `--depth=1`，约 35~45GB，`out` 约 10~20GB。
- **时间**：`timeout-minutes: 360`；4 vCPU 上一般 1.5~2.5 小时。public 仓库不计费，
  private 仓库按分钟计。
- **补丁冲突**：`git am -3` 失败会自动 `patch -p1 --fuzz=3`；两者都失败时 job 会红，
  日志里会指出 `partition.cpp` / `partitionmanager.cpp` 的 hunk。按 README 的四点手工合。
- **测什么**：刷之前先 `fastboot boot` 测试；重点验证 `/data` 解密（PIN）、mapper 分区、
  fastbootd、刷 lineage-24.0 zip。产物是 **未实机验证** 的，第一次刷建议先备份。
- **不改你的代理**：runner 是 GitHub 的独立 VM，走它自己的网络，和你本机的
  `127.0.0.1:37389` 无关。
- **换设备/内核**：改 workflow 里 `Device tree + OrangeFox config` 那一步的仓库和分支即可；
  内核是设备树里的 `prebuilt/Image.gz-dtb`，不用单独拉。

---

## 如果 standard runner 还是不够

- GitHub **larger runner**：2 vCPU/75GB、4 vCPU/150GB，需要 Team/Enterprise，按分钟计费；
- 第三方 runner（Blacksmith / Depot / Skipbox）通过 GitHub Actions 接入，磁盘 150~320GB；
- 或者把 `repo sync` 后的 `.repo` 删掉再编译（能省 10~15GB，但个别模块的 `git rev-parse`
  会失败，不建议一上来就用）。
