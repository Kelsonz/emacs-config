# Changelog

## Unreleased

## 0.3.0 – 2026-12-10

- 新增 `kelsonz-elpa-sources`：官方 ELPA 源 + 6 个国内镜像，`M-x kelsonz/select-package-archive` 切换并保存到 `var/elpa-mirror.el`，`scripts/bootstrap.el` 复用同一份选择
- README 按「键盘流 / Org 知识库 / LaTeX 公式 / GTD 闭环」四个重点重写，补充主题与公式配图、字体来源链接、ELPA 源选择与配置拓扑
- 新增 `images/` 配图（主题与公式示意图，图注标注为配色示意 / 示例数据）

## 0.2.0 – 2026-12-10

- 新增 `M-x kelsonz/doctor` / `make doctor` 环境检查；启动时汇总缺失的外部依赖

## 0.1.0 – 2026-12-09

首个整理后的版本：

- 自写空闲自动保存（`lisp/kelsonz-auto-save.el`），替换 GPLv3 的 vendored auto-save，仓库许可证改为 MIT
- Taskwarrior 集成（`init-taskwiki`）移到 `taskwiki-archive` 分支，发布线不再携带

- 模块化 init：`init.el` 按顺序加载 `lisp/init-*.el`
- Org 工作流、org-roam、LaTeX 预览/导出、macOS 输入法联动、自绘主题与启动面板
- 发布前整理：笔记目录抽成变量、非 macOS 平台防护、外部依赖与 TeX 宏包文档
- 新增 `make check`（括号检查）、`make test`（ERT）和 `scripts/bootstrap.el`（首次装包索引）
- 移除 gptel 插件；清理失效的标题栏与死代码
