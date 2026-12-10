# kelsonz 的 Emacs 配置

个人自用的 Emacs 31 配置，以 macOS 为主：Org 笔记与 GTD、org-roam、LaTeX 公式预览、中文输入法联动、自绘主题和启动面板。

`master` 只接受合并，开发走独立分支，完成后合并回 `master`。

## 这套配置解决什么问题

它不是“又一个 dotfiles 集合”，而是围绕中文写作与研究场景长期打磨的工作台：

- **中文优先**：中英混排自动空格、CJK 字体比例、LaTeX 公式里的中文（xeCJK）、双拼输入法随 Evil 状态自动切换；代码和公式区域保持英文。
- **Org 作为个人操作系统**：五态 TODO、agenda 仪表盘、capture / refile / 归档 / 取消归档、clock 与今日日记联动、面包屑与 checkbox 进度——任务、笔记、时间记录共用一套文件体系。
- **org-roam 笔记流**：分类 capture 模板、自绘候选列表（分类色标、tag、最近访问），笔记与日记/任务互相链接。
- **LaTeX 预览体验**：xelatex + dvisvgm 的 SVG 预览，后台批量并行渲染，公式大小跟随字号；中文 PDF 用 ctex + Fandol，换机器不依赖系统字体。
- **一致的视觉**：paper / amber / phosphor 三套自绘主题 + 启动面板；face 与主题分离，换主题不破坏语义色。
- **工程化**：模块化加载、原子提交、ERT 测试、`make check`、首次 bootstrap、外部依赖缺失时降级、`local.el` 私有覆盖、私有仓与公开快照双轨发布。

适合拿来参考或摘取模块（agenda 美化、roam picker、公式预览、输入法联动等）；不适合想要“零配置发行版”或不愿安装 TeX / 字体 / `macism` 的人。个人路径、字体和机器差异都收在 `lisp/local.el` 与对应的 `defcustom`，替换成本低。

## 特性

- **模块化启动**：`init.el` 按顺序加载 `lisp/init-*.el`，`early-init.el` 负责包系统与启动期优化
- **Org 工作流**：DOING / NEXT / TODO / DONE / CANCEL 五态、agenda 自定义视图、tab-line 面包屑、clock 显示、归档/取消归档、checkbox 进度统计
- **org-roam**：分类 capture 模板、自绘候选列表（分类色标、内联 tags、右对齐时间）
- **LaTeX**：xelatex + dvisvgm 的 SVG 预览、后台批量并行渲染、预览尺寸跟随字号、ctex + Fandol 中文导出
- **输入法**：Evil 状态联动 macOS 输入源（macism + sis），代码/公式区保持英文，中文正文里有「临时英文区」
- **主题与界面**：paper / amber / phosphor 三套自绘主题、doom-modeline、启动面板
- **工程化**：`no-littering` 收敛运行期文件、recentf 持久化、自动保存、ERT 测试

## 目录结构

| 路径 | 说明 |
| --- | --- |
| `early-init.el` | 包系统、GC、启动期 file-name-handler 优化 |
| `init.el` | 入口，按顺序加载 `lisp/` 模块 |
| `lisp/init-*.el` | 按职责拆分的配置模块（启动/补全/导航/开发/终端/键位/输入法/LaTeX/Org/roam/面板/UI） |
| `lisp/kelsonz-*.el` | 自写功能模块（主题基座、Org 面包屑/时钟/预览/时间树、roam picker 等） |
| `scripts/` | `check.el` 静态检查、`bootstrap.el` 首次装包索引 |
| `tests/` | ERT 测试；`test/` 是早期的 agenda 样式演示 |
| `docs/` | 配置演进时间线等文档 |

## 环境要求

- **Emacs 31.1**（开发环境；更老版本未验证）。`emacs --version` 确认
- **macOS**（Apple Silicon；Intel 应该也可用）
- **Git**（Magit、以及从 GitHub 拉取配置）
- 外部命令、字体和 TeX 宏包见下一节；缺了不会让 Emacs 启动失败，但对应功能会不可用

## 外部依赖

配置主体是纯 Elisp，但以下功能会调用外部程序。装完外部程序需要**重启 Emacs**（部分路径在启动时探测并缓存）。

| 功能 | 依赖 | 安装（macOS） | 缺失时的行为 |
| --- | --- | --- | --- |
| LaTeX 公式预览 | `xelatex`、`dvisvgm` | MacTeX，或 BasicTeX + `tlmgr`（见下） | 预览回退到 Org 默认流程；通常仍无法渲染，但不影响启动 |
| LaTeX PDF 导出 | `latexmk`、`xelatex`，以及 `ctex` / `fandol` / `xecjk` / `amsfonts` | 同上 | 保留 Org 默认导出（pdflatex），中文导出会失败 |
| 笔记全文搜索 | `ripgrep` | `brew install ripgrep` | `SPC f g`（`kelsonz/search-notes`）报错或无结果 |
| 输入法自动切换 | `macism` | `brew install laishulu/homebrew/macism` | 切换静默失效，手动输入法不受影响 |
| 终端 vterm | `cmake`、`libtool`（编译动态模块） | `brew install cmake libtool` | 首次 `M-x vterm` 时编译失败；term / eshell 不受影响 |
| 终端默认 shell | `zsh` | 系统自带 | 回退到 `shell-file-name` |
| Magit | `git` | 系统自带 / Xcode CLT | Magit 不可用 |
| 图标与字体 | 见「字体」小节 | 手动安装 | Emacs 回退到其他字体，图标可能显示为方框 |

### TeX Live 说明

预览和导出依赖 XeLaTeX 及若干宏包。MacTeX 完整版已包含；BasicTeX 需要补装：

```sh
sudo tlmgr update --self
sudo tlmgr install xetex dvisvgm latexmk ctex fandol xecjk amsfonts
```

- `dvisvgm` 也可以 `brew install dvisvgm`，但 Homebrew 版与 TeX Live 的 `texmf-dist` 不共享，需要按 `lisp/init-latex.el` 头部注释建 symlink，否则找不到 TikZ/字体资源
- 公式里的中文默认用 `STKaiti`（macOS 自带），找不到时回退 `Songti SC`；Linux 上请安装 CJK 字体并改 `kelsonz/latex-cjk-font`
- 启动时用 `executable-find` 探测 `xelatex` / `dvisvgm` / `latexmk`；缺任何一个就保留 Org 默认行为，不会写死不存在的路径

### 字体

| 字体 | 用途 |
| --- | --- |
| iA Writer Duo Nerd Font | 正文/默认等宽 |
| iMWritingMono Nerd Font Mono | doom-modeline 的 nerd-icons 图标 |
| JetBrains Mono | 代码、表格、公式等等宽场景 |
| Georgia | 比例字体（`variable-pitch`） |
| STKaiti | 中文正文与 Org 标题 |
| 字酷堂匡山楷书 简 | mode-line 中文 |

字体缺失不会报错，Emacs 会回退到系统字体；图标字体缺失时 nerd-icons 会显示方框。

## 安装

```sh
# 已有配置先备份
mv ~/.emacs.d ~/.emacs.d.bak

git clone https://github.com/Kelsonz/emacs-config.git ~/.emacs.d

# 首次需要联网：先刷新 ELPA 索引，再启动 Emacs 自动装包
emacs -Q --batch -l ~/.emacs.d/scripts/bootstrap.el
emacs
```

首次启动会从 USTC 镜像安装缺失的包（`use-package` 的 `:ensure`）。如果网络访问不到 USTC，先改 `lisp/init-elpa.el` 里的 `package-archives`。装包失败时 `init.el` 会中断——先保证能联网再启动。然后：

1. 创建 `lisp/local.el`（已被 `.gitignore` 排除），覆盖笔记路径等个人设置（见「本机私有配置」）
2. 安装上面列出的字体和命令行工具
3. 笔记目录按下面的约定组织：

```
~/org/
├── roam/               # org-roam 库
├── capture/Task.org    # 收集箱
├── Journal.org         # 日记/会议
├── archive/            # 归档（按年/月）
└── .agenda_files       # org-agenda 文件列表
```

笔记目录不存在时配置仍能启动，只是 org-roam 自动同步、capture、agenda 不可用。

## 环境检查

换新机器或怀疑缺东西时，先跑：

```sh
make doctor
# 或启动 Emacs 后 M-x kelsonz/doctor
```

检查 Emacs 版本、SQLite、外部命令（`rg` / `xelatex` / `dvisvgm` / `latexmk` / `macism` / `cmake` / `libtool` / `git` / `zsh`）、TeX 宏包和字体，并说明缺失时哪些功能不可用。缺失项只禁用对应功能，不会让 Emacs 启动失败；启动时也会汇总提示一次（`kelsonz/doctor-warn-on-startup` 设为 nil 可关闭）。

## 个性化

| 变量 | 位置 | 作用 |
| --- | --- | --- |
| `kelsonz/notes-directory` | `lisp/local.el` | 笔记根目录（默认 `~/org`） |
| `kelsonz/notes-search-directory` | `lisp/local.el` | 全文搜索根目录（默认 `~/org`） |
| `kelsonz/font-mono` 等 | `lisp/init-ui.el` | 字体族与字号 |
| `kelsonz/frame-transparency` | `lisp/init-ui.el` | 窗口透明度 |
| `kelsonz/latex-cjk-font` | `lisp/init-latex.el` | LaTeX 预览的中文字体 |
| 默认主题 | `init.el` | `load-theme` 那一行 |

### 本机私有配置

个人路径、字体等建议写在 `lisp/local.el`（`.gitignore` 已排除），`init.el` 在启动早期加载：

```elisp
(setq kelsonz/notes-directory "~/org"
      kelsonz/notes-search-directory "~/org")
```

## 常用键位

| 按键 | 命令 |
| --- | --- |
| `SPC` | leader（`C-SPC` 为全局前缀） |
| `SPC a` / `SPC c` | agenda / capture |
| `SPC f f` / `SPC f g` / `SPC f d` | 找笔记 / 全文搜索 / 今日日记 |
| `C-M-j` | consult-buffer |
| `C-c n l/f/i/j/v/g` | org-roam 系列 |
| `C-x g` | magit-status |
| `C-c t` | 插入时间标题 |
| `C-c p` / `C-c P` | logos 前后翻页 |
| `M-o` | ace-window |

## 开发与检查

```sh
make check   # 读取所有 .el，检查括号/读取错误
make test    # 跑 ERT 测试（mret / roam picker）
```

合并到 `master` 前建议做一次启动自检：

```sh
emacs --batch -l early-init.el -l init.el --eval '(progn (princ "INIT-OK\n") (setq kill-emacs-hook nil))'
```

## 已知限制

- 以 macOS 为主：`sis` / `macism`、Apple 字体回退、Command 键映射只在 `system-type` 为 `darwin` 时生效；Linux 上其余配置可正常加载
- 旧版 `title-bar-style` 隐藏标题栏的写法在 Emacs 31 已失效，已移除
- 字体/TeX/macism 缺失时不会报错，但相关功能会静默降级

## 许可证

MIT（见 [`LICENSE`](LICENSE)）。仓库不再包含第三方 GPL 代码；原先 vendored 的 auto-save 已换成自写的 [`lisp/kelsonz-auto-save.el`](lisp/kelsonz-auto-save.el)。
