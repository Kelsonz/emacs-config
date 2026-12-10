# kelsonz 的 Emacs 配置

个人自用的 Emacs 31 配置，以 macOS 为主。它围绕四件事长期打磨：**全程不离开键盘**、**Org 当笔记系统**、**公式边写边渲染**、**capture → agenda → daily 的 GTD 闭环**。

![paper-light 主题下的 Org 缓冲](images/theme-paper-light.png)

*默认主题 `kelsonz-paper-light`：Org 笔记、代码块、TODO 状态与 doom-modeline 同屏。*

- **适合**：想参考或摘取模块的人（agenda 美化、roam picker、公式预览、输入法联动等），或想找一套中文优先的配置起点的人。
- **不适合**：想要「零配置发行版」的人，或不愿安装 TeX、字体、`macism` 的人。

## 1. 全程不离开键盘

编辑手感是 Vim（Evil），其余交给 Emacs 的定制能力：找文件、补全、搜索、切窗口、Git、换主题都在 leader 键上，按 `SPC` 会等键提示（which-key），不用背键位表。

- **模态编辑**：Evil + evil-collection 覆盖 dired、magit、vterm、eshell、info 等常用界面；状态标签做成单字母彩带（N / I / V），一眼看到当前模式。
- **leader 键**：`SPC` 为前缀，`C-SPC` 是同一套 leader 的全局前缀（因此不再是 `set-mark-command`）；完整入口见[常用键位](#常用键位)。
- **搜索与跳转**：`C-M-j` 切 buffer，`SPC f r` 最近文件，`SPC f o` 当前大纲，`SPC f g` 全文 rg；avy 负责视线内跳转。
- **窗口与布局**：`SPC w -` / `SPC w \` 左右 / 上下分屏，`M-o` 跳窗口，`C-c w u` / `C-c w r` 撤销 / 重做布局（winner-mode）。
- **补全与输入**：corfu + cape + yasnippet 负责补全和 snippet；`SPC o s` 用 hydra 调字号，`SPC o e` 求值、`SPC o c` 打开本配置。
- **文本编辑细节**：undo-tree 撤销树、drag-stuff 拖动行/区域、hungry-delete 删空白、evil-nerd-commenter 注释、rainbow-delimiters 括号着色。

## 2. Org 是笔记系统，org-roam 是数据库

所有文字都是普通 `.org` 文件：任务、笔记、日记、会议、错题共用一套目录与链接语法。org-roam 把这些文件索引进 SQLite，提供双向链接、标签与候选列表，但文件本身始终可读、可 grep、可单独搬走。

- **文本元素**：标题、列表、表格、代码块（`C-c '` 进专用编辑缓冲）、图片（org-download 拖入）、链接、公式、checkbox、标签、属性抽屉、时间戳。org-modern 负责整体渲染，org-appear 让强调符随光标显隐，visual-fill-column 控制行宽，pangu-spacing 补中英混排空格。
- **org-roam**：`SPC f f` 打开自绘候选列表（分类色标、内联 tag、右对齐修改时间），`SPC f i` 插入节点，`C-c n l` 打开侧边反向链接，`SPC f s` 搜 roam 节点。
- **分类 capture**：cpp / python / algo / sys / tool / math / ai / life / meta / default 十类模板，落到 `roam/<分类>/` 并自动打 tag；default 是收件箱。
- **日记与会议**：daily note 走 `roam/journal/`，`Journal.org` 用 datetree 记 Journal / Meeting，两者都能被 agenda 与链接引用。
- **不脆**：整个知识库是纯文本目录，复制 `~/org` 就能搬家；导出时坏链接只标记不中断。

## 3. LaTeX：边写边渲染

![LaTeX 公式预览（示例数据）](images/latex-preview.png)

*示例数据：一篇虚构的随机分析笔记。`$...$` 源码在光标离开后原位渲染成 SVG，回到公式上又变回源码。*

- **输入**：cdlatex 在数学标签内用缩写展开 `\frac`、`\int`、`\mathbb` 等；`$...$` / `$$...$$` 直接写公式，不用切环境。
- **实时渲染**：org-fragtog 盯着光标——停在公式上显示源码，光标离开立刻渲染；渲染走 xelatex + dvisvgm 的 SVG，Retina 下无锯齿。
- **不卡输入**：批量渲染交给后台 worker（按 CPU 数自动取 2–6 个并行），主进程只插图；预览尺寸用锚点跟随字号，换字体不用手调 `:scale`。
- **中文进公式**：xeCJK + 楷体让公式里的中文与正文一致；中文 PDF 导出用 ctex + Fandol，换机器不赌系统字体。
- **导出**：优先用 latexmk，中间产物收进 `build/`；编译失败时先删旧 PDF，不会把上一次的结果当成功。

## 4. GTD：capture → agenda → daily

![agenda 自定义视图](images/agenda.png)

*`SPC a d` 的 Dashboard 视图：当日时间线、NEXT 与 DOING 分区。*

- **收集**：`SPC c` 进 capture——`f` Task List（进 `capture/Task.org` 的 Inbox）、`j j` Journal、`j m` Meeting、`e` Errata。收集时就带上创建时间、项目与时间戳，之后不用再补。
- **整理**：Inbox 里 refile 到项目树；任务按 DOING / NEXT / TODO / DONE / CANCEL 五态流转，clock-in 自动切到 DOING。
- **执行**：`SPC a` 打开 agenda：`d` Dashboard（当日时间线 + NEXT + DOING）、`n` 只看 Next、`c` 按上下文（@computer / @home / @office / @phone / @errands / @anywhere）、`r` 周回顾（含 stuck 项）。
- **记录**：clock 显示在 header-line 并镜像到当天日记；`M-x kelsonz/org-clock-unarchive-entry` 把条目连同日记镜像一起恢复。
- **日记**：启动默认落在今天的 daily note（`SPC f d` 随时回到今天，`SPC f j` 捕获到当天），条目按时间戳排列、与任务互相链接；`SPC d` 唤回启动面板看今日概览。

## 主题：paper / amber / phosphor

三组配色、共 5 个主题：`kelsonz-paper-light`（默认，暖纸底）、`kelsonz-amber-light` / `kelsonz-amber-dark`、`kelsonz-phosphor-light` / `kelsonz-phosphor`。`SPC o t` 用 consult-theme 即时切换，不用改配置。

![amber-dark 主题](images/theme-amber-dark.png)

*amber-dark：深蓝灰底 + 亮色强调，夜间写作。*

![phosphor-light 主题](images/theme-phosphor-light.png)

*phosphor-light：米白纸面 + 森林绿主色，清淡耐看；paper-light 见页首。*

face 与主题分离：TODO 状态、agenda 分区、outline 层级这些语义色由 `kelsonz-theme-base.el` 按主题调色板统一定义，切换主题不会冒出读不清的硬编码颜色。图为配色示意，按主题文件取色绘制。

## 打磨细节

### 输入法：Emacs 状态与 macOS 输入源同步

写中文时自动中文输入，看代码、写代码、敲公式时自动英文——这件事由 `macism`（切 macOS 输入源）+ `sis`（管 Evil/minibuffer）协作完成，细节都在 `lisp/init-input.el`：

- **按下 `i` 才切，按 `Esc` 不管**：只在进入 Evil 插入模式时判断上下文。代码块、行内代码、`#+begin_src`、LaTeX 公式（`$...$` / `$$...$$` / 环境）里保持英文，正文切中文，minibuffer 交给 sis 保英文。
- **临时英文区**：在中文正文里直接敲英文字母，进入临时英文区（英文字母粘滞、不触发输入法切换）；连按两个空格结束并切回中文，多余空格收成一个。不用手动 `C-\`。
- **双拼**：默认中文输入源 ID 是系统「简体中文 - 双拼」，英文是 `com.apple.keylayout.ABC`，普通拼音改 `kelsonz/input-source-chinese` 即可。
- **竞态处理**：切换请求只保留最新一次（`--pending` + `--last`），避免连续按 `C-c` / `C-x` 前缀时连开多个 `macism` 进程拖慢按键，也避免晚到的进程把输入法拨回英文。
- 只在 `darwin` 下生效；Linux 上整个模块安静跳过。

### 自绘 roam 候选列表

`SPC f f` 不用字符串模板拼列，而是按像素排版：分类色标、内联 tag、右对齐的修改时间（今天 `HH:MM`、昨天、N 天前、`MM-DD`）、点状引导线；中英混排不会错位，窗口太窄自动降级成单列。

### agenda 的读图顺序

状态标签用整块色带（不是缩小的小标签），NEXT / Active / Stuck 等区块各有一行下划线；当前行用暖沙底、clock-in 用青色上下线标记，选区保留标签自己的颜色——扫一眼就能分清「现在该干什么」。

### 公式预览引擎

org 自带的预览是同步 `call-process`，一条条渲染会卡住输入。这里把渲染拆成独立 worker 进程批量并行，主进程只负责替换图片；预览尺寸存锚点（`var/latex-preview-scale.el`），换字号后按 `frame-char-height` 比例跟随。

## 环境要求

- **Emacs 31.1**（开发环境）。低于该版本时 `init.el` 会警告并继续，部分功能可能不可用
- **macOS**（Apple Silicon 实测；Intel 未验证）
- **带 SQLite 的 Emacs 构建**（org-roam 依赖）
- **Git**（Magit 与克隆配置；首次运行会触发 Xcode Command Line Tools 安装，或 `brew install git`）
- 外部命令、字体和 TeX 宏包见下一节；缺了不会让 Emacs 启动失败，但对应功能会不可用

## 外部依赖

配置主体是纯 Elisp，但以下功能会调用外部程序。装完外部程序后重启 Emacs 最稳妥（部分路径在对应功能加载时探测并缓存）。

| 功能 | 依赖 | 安装（macOS） | 缺失时的行为 |
| --- | --- | --- | --- |
| LaTeX 公式预览 | `xelatex`、`dvisvgm` | MacTeX，或 BasicTeX + `tlmgr`（见下） | 预览回退到 Org 默认流程，通常仍无法渲染；不影响启动 |
| LaTeX PDF 导出 | `latexmk`，以及 `xelatex` / `ctex` / `fandol` / `xecjk` / `amsfonts` | 同上 | 缺 `latexmk` 时仍用 Org 默认导出命令（编译器已是 `xelatex`），只是不做 `build/` 中间产物隔离；缺 `xelatex` 或宏包时中文导出失败 |
| 笔记全文搜索 | `ripgrep` | `brew install ripgrep` | `SPC f g`（`kelsonz/search-notes`）报错 |
| 输入法自动切换 | `macism` | `brew install laishulu/homebrew/macism` | 切换静默失效，手动切换输入法不受影响 |
| 终端 vterm | `cmake`、`libtool`（编译动态模块） | `brew install cmake libtool` | 首次 `M-x vterm` 询问是否编译；确认后编译失败。term / eshell 不受影响 |
| 终端默认 shell | `zsh` | macOS 10.15+ 自带 | `term` / `shell` 回退 `shell-file-name`；vterm 的 shell 由 `vterm-shell` 决定（默认 `shell-file-name`） |
| Magit | `git` | Xcode Command Line Tools，或 `brew install git` | Magit 不可用 |
| 图标与字体 | 见「字体」小节 | 手动安装 | Emacs 回退到其他字体，图标可能显示为方框 |

### TeX Live 说明

预览和导出依赖 XeLaTeX 及若干宏包。TeX Live / MacTeX 完整安装通常已自带；BasicTeX 需要补装：

```sh
sudo tlmgr update --self
sudo tlmgr install xetex dvisvgm latexmk ctex fandol xecjk amsfonts
```

- `dvisvgm` 也可以 `brew install dvisvgm`，但 Homebrew 版与 TeX Live 的 `texmf-dist` 不共享，需要按 `lisp/init-latex.el` 头部注释建 symlink，否则找不到 TikZ/字体资源
- 公式里的中文：macOS 默认 `STKaiti`、回退 `Songti SC`；非 macOS 默认 `Noto Serif CJK SC`。装了别的 CJK 字体时用 `kelsonz/latex-cjk-font` 覆盖
- `xelatex` / `dvisvgm` / `latexmk` 在对应功能加载时用 `executable-find` 探测，缺失就保留 Org 默认设置；装完外部程序后跑一次 `make doctor` 自查

### 字体

| 字体 | 用途 | 来源 |
| --- | --- | --- |
| iMWritingDuo Nerd Font | 正文默认字体（iA Writer Duo 的 Nerd Font 补丁版） | [iA Fonts](https://github.com/iaolo/iA-Fonts) + [Nerd Fonts 补丁](https://github.com/ryanoasis/nerd-fonts/tree/master/patched-fonts/iA-Writer) |
| iMWritingMono Nerd Font Mono | doom-modeline 的 nerd-icons 图标 | [iA Fonts](https://github.com/iaolo/iA-Fonts) + [Nerd Fonts 补丁](https://github.com/ryanoasis/nerd-fonts/tree/master/patched-fonts/iA-Writer) |
| JetBrains Mono | 代码、表格、公式等等宽场景 | [JetBrains Mono](https://www.jetbrains.com/lp/mono/) |
| Gentium Plus | Org 文档标题 / 章节标题的英文 | [SIL Gentium](https://software.sil.org/gentium/) |
| Georgia | 比例字体（`variable-pitch`） | macOS 自带；[Microsoft 字体页](https://learn.microsoft.com/en-us/typography/font-list/georgia) |
| STKaiti | 中文正文（全局） | macOS 自带「楷体-简」，无需下载 |
| 字酷堂匡山楷书 简 | Org 标题中文与 mode-line 中文 | [方正字库](https://www.foundertype.com/)（付费商用字体） |

字体缺失不会报错，Emacs 会回退到系统字体；图标字体缺失时 nerd-icons 会显示方框。想省事可以用 `brew install --cask font-jetbrains-mono font-jetbrains-mono-nerd-font` 装等宽字体，iA 系列从上面的 GitHub 仓库下载后双击安装。

## 安装

```sh
# 已有配置先备份
mv ~/.emacs.d ~/.emacs.d.bak

git clone https://github.com/Kelsonz/emacs-config.git ~/.emacs.d

# 首次需要联网：先刷新 ELPA 索引，再启动 Emacs 自动装包
emacs -Q --batch -l ~/.emacs.d/scripts/bootstrap.el
emacs
```

首次启动会从默认镜像（USTC）安装缺失的包（`use-package` 的 `:ensure`）。单个包装失败时 `use-package` 只打印 `Failed to install …` 警告并继续，缺的是该功能；但如果失败的是 `:demand t` 的包（如 `no-littering`），启动会直接报错中断。换源见下一节，索引刷新和 Emacs 启动读的是同一份选择。然后：

1. 创建 `lisp/local.el`（已被 `.gitignore` 排除），覆盖笔记路径等个人设置（见[本机私有配置](#本机私有配置)）
2. 安装上面列出的字体和命令行工具
3. 笔记目录按下面的约定组织（目录不存在时配置仍能启动，只是 org-roam 自动同步、capture、agenda 不可用）：

```text
~/org/
├── roam/                       # org-roam 库
│   ├── journal/                # daily note（默认启动打开当天）
│   └── <分类>/                 # cpp / python / algo / sys / tool / math / ai / life / meta / default
├── capture/Task.org            # 收集箱
├── Journal.org                 # agenda 用的日记 / 会议文件
├── archive/<年>/<月>/          # 归档（按 datetree）
└── .agenda_files               # org-agenda 文件列表
```

装好后先跑一次体检：

```sh
make doctor
# 或启动 Emacs 后 M-x kelsonz/doctor
```

`make doctor` 在终端检查 Emacs 版本、SQLite、外部命令（`rg` / `xelatex` / `dvisvgm` / `latexmk` / `macism` / `cmake` / `libtool` / `git` / `zsh`）和 TeX 宏包；字体在 batch 下显示「无法检测」，需要在图形界面里跑 `M-x kelsonz/doctor`。缺失项只禁用对应功能，不会让 Emacs 启动失败；启动时也会汇总提示一次（`kelsonz/doctor-warn-on-startup` 设为 nil 可关闭）。

## 选择 ELPA 源

镜像地址不再写死在配置里，统一由 `lisp/kelsonz-elpa-sources.el` 管理。装包慢或索引拉不下来时，交互切换：

```text
M-x kelsonz/select-package-archive
```

会列出官方源与国内常用镜像，选中后立即生效、可选刷新索引，并写入 `var/elpa-mirror.el`（已在 `.gitignore` 里）。下次启动 `init.el` 和 `scripts/bootstrap.el` 都读同一份选择，不用改两处。

| key | 源 | 根地址 |
| --- | --- | --- |
| `official` | 官方源 | elpa.gnu.org / elpa.nongnu.org / melpa.org |
| `tuna` | 清华 TUNA | <https://mirrors.tuna.tsinghua.edu.cn/elpa/> |
| `ustc` | 中科大 USTC（默认） | <https://mirrors.ustc.edu.cn/elpa/> |
| `nju` | 南京大学 NJU | <https://mirrors.nju.edu.cn/elpa/> |
| `sjtug` | 上海交大 SJTUG | <https://mirrors.sjtug.sjtu.edu.cn/emacs-elpa/> |
| `tencent` | 腾讯云 | <https://mirrors.cloud.tencent.com/elpa/> |
| `aliyun` | 阿里云 | <https://mirrors.aliyun.com/elpa/> |

也可以写进配置再应用：

```elisp
(setq kelsonz/elpa-mirror 'tuna)
(kelsonz/elpa-apply-mirror)
```

`kelsonz/elpa-archives-for` 返回某个源的 `package-archives`，`kelsonz/elpa-source-keys` 列出全部可选 key；测试见 `tests/kelsonz-elpa-sources-test.el`。

## 配置结构

| 路径 | 说明 |
| --- | --- |
| `early-init.el` | 包系统、GC、启动期 file-name-handler 优化，以及 macOS native-comp 部署目标修补 |
| `init.el` | 入口，按顺序加载 `lisp/` 模块 |
| `lisp/init-*.el` | 按职责拆分的配置模块（启动/补全/导航/开发/终端/键位/输入法/LaTeX/Org/roam/面板/UI） |
| `lisp/kelsonz-*.el` | 自写功能模块：主题基座与 5 个主题、空闲自动保存、Org 时钟 / 预览 / 今日日记、roam picker、ELPA 源选择、doctor 等 |
| `scripts/` | `bootstrap.el` 首次装包索引、`check.el` 静态检查、`doctor.el` 环境检查、`publish.sh` 生成公开快照 |
| `tests/` | ERT 测试（`make test`） |
| `images/` | README 配图 |

加载拓扑（`init.el` 的 require 顺序）：

```text
early-init.el          包系统前置：GC / file-name-handler / macOS native-comp / custom-file
  └─ init.el
       ├─ init-startup.el        基础 UI、编码、启动优化
       ├─ local.el               本机私有覆盖（gitignored，可缺省）
       ├─ kelsonz-theme-base.el + 5 个主题文件
       ├─ init-elpa.el           包源与 use-package ──► kelsonz-elpa-sources.el
       ├─ init-completion.el     补全：corfu / cape / yasnippet / no-littering
       ├─ init-navigation.el     vertico / consult / avy / embark
       ├─ init-development.el    flycheck / magit / undo-tree / 面包屑 / which-key
       ├─ init-term.el           vterm / eshell / 自动保存
       ├─ init-kbd.el            Evil / general / leader 键
       ├─ init-input.el          macism + sis 输入法联动
       ├─ init-latex.el          xelatex + dvisvgm 公式预览与导出
       ├─ init-org.el            Org / agenda / capture / 时间树
       ├─ init-roam.el           org-roam 与分类模板
       ├─ init-dashboard.el      启动面板
       └─ init-ui.el             字体 / doom-modeline / 透明度
```

私有仓另有 `AGENTS.md`（协作规范）、`docs/`（配置演进时间线）和 `test/`（早期测试脚本）。公开仓只接收 `master` 的脱敏快照：`scripts/publish.sh` 会移除这些内容并把历史压成单个提交，`make publish` 即同一条命令。

## 常用键位

| 按键 | 命令 |
| --- | --- |
| `SPC` | leader；`C-SPC` 是同一个 leader 的全局前缀，因此不再是 `set-mark-command` |
| `SPC a` / `SPC c` | agenda / capture |
| `SPC f f` / `SPC f i` / `SPC f d` | 找笔记 / 插入节点 / 今日日记 |
| `SPC f g` / `SPC f r` / `SPC f o` | 全文搜索 / 最近文件 / 当前大纲 |
| `SPC d` | 启动面板 |
| `SPC o t` | 换主题（consult-theme） |
| `SPC w -` / `SPC w \` | 左右 / 上下分屏 |
| `C-c w u` / `C-c w r` | 撤销 / 重做窗口布局 |
| `C-M-j` | consult-buffer |
| `C-c n l/f/i/j/v/g` | org-roam 系列 |
| `C-x g` | magit-status |
| `C-c t` | 插入时间标题（Org 缓冲内） |
| `C-c p` / `C-c P` | logos 前后翻页 |
| `M-o` | ace-window |

## 个性化

| 变量 | 位置 | 作用 |
| --- | --- | --- |
| `kelsonz/notes-directory` | `lisp/init-startup.el`（建议在 `lisp/local.el` 覆盖，默认 `~/org`） | 笔记根目录 |
| `kelsonz/notes-search-directory` | 同上 | 全文搜索根目录 |
| `kelsonz/elpa-mirror` | `lisp/kelsonz-elpa-sources.el`（默认 `ustc`） | ELPA 源，见[选择 ELPA 源](#选择-elpa-源) |
| `kelsonz/font-mono` 等 | `lisp/init-ui.el` | 字体族与字号 |
| `kelsonz/frame-transparency` | `lisp/init-ui.el` | 窗口透明度 |
| `kelsonz/latex-cjk-font` | `lisp/init-latex.el` | LaTeX 预览的中文字体 |
| `kelsonz/org-startup-daily` | `lisp/kelsonz-org-today.el` | 启动是否打开今日日记（nil 则落在启动面板） |
| 默认主题 | `init.el` 的 `load-theme` | `kelsonz-paper-light`；`SPC o t` 切换 |

### 本机私有配置

个人路径、字体和机器差异都收在 `lisp/local.el`（`.gitignore` 已排除，`init.el` 在启动早期加载）与对应的 `defcustom`，替换成本低：

```elisp
(setq kelsonz/notes-directory "~/org"
      kelsonz/notes-search-directory "~/org")
```

## 开发与检查

```sh
make bootstrap   # 只刷新 ELPA 索引（首次安装用）
make check       # 读取所有 .el，检查括号/读取错误
make test        # 跑 ERT 测试（mret / roam picker / ELPA 源）
make doctor      # 环境体检
make publish     # 生成公开仓脱敏快照并推送
```

`elpa/`、`var/`、`eln-cache/`、`org-roam.db` 都在 `.gitignore` 里，不随仓库；全新 clone 建议先联网启动一次 Emacs 装包，否则 `tests/` 里的 roam-picker 测试可能因缺依赖失败。

`master` 只接受合并，开发走独立分支，完成后合并回 `master`；提交按原子化约定，一个提交只做一件事。合并前建议做一次启动自检（在仓库根目录执行）：

```sh
cd ~/.emacs.d
emacs -Q --batch -l early-init.el -l init.el --eval '(progn (princ "INIT-OK\n") (setq kill-emacs-hook nil))'
```

它只验证模块能加载完；GUI 字体、主题和启动页仍需人工启动确认。

## 已知限制

- 以 macOS 为主：`sis` / `macism`、Apple 字体回退、Command 键映射只在 `system-type` 为 `darwin` 时生效；其余模块未在 Linux 实测
- `early-init.el` 会修补 `MACOSX_DEPLOYMENT_TARGET`，避免 macOS 26/27 上 libgccjit 推算出的非法部署目标导致 native-comp 失败
- 旧版用 `(featurep 'mac)` 隐藏标题栏的代码从未生效，已删除
- 字体/TeX/`macism` 缺失不会让 Emacs 启动失败：启动时 `kelsonz/doctor` 会汇总提示，缺的功能降级为不可用或静默失效

## 许可证

MIT（见 [`LICENSE`](LICENSE)）。仓库不再包含第三方 GPL 代码；原先 vendored 的 auto-save 已换成自写的 [`lisp/kelsonz-auto-save.el`](lisp/kelsonz-auto-save.el)。
