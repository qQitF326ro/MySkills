---
name: python-script-creation
description: 当从零新建或修改 Python 脚本时使用（单脚本、文件批处理、调用外部程序、可打包 EXE）。涵盖适用范围、文件与目录结构、命名规则、依赖与版本管理、命令行参数与 INI 分工、同名 INI、日志分流、.py/EXE 路径基准、错误处理、测试与验证、代码风格与类型约束、安全注意事项、禁止事项与提交前自检清单；不规定脚本性能优化与 Web 服务等多文件工程化。
---

# Python 脚本创建与修改规范

本技能面向「第一次写某个脚本」：从零建一个能交付、能二次运行的 Python 文件。核心做法是复用 `assets/template.py`：**每次运行由调用方传入的目录 / 文件走命令行参数；脚本目录旁固定的清单（csv/txt）与策略项放同名 INI**。日志分流，路径按 .py / EXE 分别处理。

通用行为（先读后改、最小修改、文件系统安全、输出与自检）遵循用户级 `AGENTS.md`，这里不复述；本技能只规定 Python 专属细则，冲突时以本技能更具体的规定为准。

## 适用范围

- 从零创建可交付、可二次运行的单文件 Python 脚本：单脚本、文件批处理、调用外部程序、可打包 EXE。
- 修改已有脚本时作为约定参考（见「修改已有脚本」）。
- 不规定：脚本性能优化、Web 服务与多文件包工程化；超出单文件交付形态时先与用户确认方案再动手。

## 三条原则

1. **先简单能用，再谈复杂。** 默认顺序执行、默认不引入第三方依赖；有明确理由才加并发、进程或新库。
2. **数据安全优先。** 删除、覆盖、移动前先确认对象与范围；UNC / 网络路径不删除文件，替换前先备份。
3. **按来源分工。** 每次运行传入的目录 / 文件用命令行参数；随程序固定的清单与策略项才进 INI。两者都不写死在代码里。

## 文件与目录结构

- 交付默认单文件 `脚本名.py`，基于 `assets/template.py` 裁剪；确需拆分模块时先说明理由，入口仍唯一（`main()` / `_run()`）。
- 程序目录 = 脚本 / EXE 所在目录。可写产物全部落在程序目录或其子目录：`脚本名.ini`、`*_info_*.log`、`*_error_*.log`、`failed_*.csv`、`backup\`；不散落当前工作目录。
- 输出默认写到独立目录或加后缀，不与输入混放、不覆盖输入目录（见 `references/data-integrity.md`）。
- 临时文件放系统临时目录或程序目录下 `temp\` 子目录，只清理本任务创建的。
- 随包只读资源与用户可写文件的路径区分见「运行目录：.py 与 EXE 不同」与 `references/pyinstaller.md`。

## 命名规则

- 脚本文件名：ASCII 小写 + 下划线（如 `batch_rename.py`）；交付名（EXE / INI / 日志前缀）可用中文，统一由模板 `get_app_name()` 派生，保证三处一致。
- 函数 `snake_case`，常量 `UPPER_SNAKE`，类型 / 类 `PascalCase`；模块级默认配置集中在 `DEFAULT_CONFIG`。
- 日志与产物文件名固定模式：`<脚本名>_info_YYYYmmdd_HHMMSS.log`、`<脚本名>_error_YYYYmmdd_HHMMSS.log`、`failed_YYYYmmdd_HHMMSS.csv`。
- 同一概念在命令行参数、INI 键、日志字段中用同一名称，不出现 `target` / `target_dir` / `INPUT_DIR` 混指。

## 从零创建的步骤

1. 确认输入来源：哪些是每次运行传入的目录 / 文件，哪些是脚本目录旁固定的清单（csv/txt）；再确认输出到哪、临时目录、是否需要 EXE、是否必须支持 Windows 7。
2. 选环境（见「运行环境」），确认 `python --version` 可用。
3. 读 `references/template-map.md`，只读模板需要的小节，复制并按需裁剪。
4. 加命令行参数：位置参数接收目标目录 / 文件（必填，`--only-failed` 场景可省略）；INI 只留固定清单路径与策略项。
5. 改 `DEFAULT_CONFIG`：只保留本次真正需要的配置项，注释用中文说明；不要预填本次运行的目标目录 / 文件。
6. 在 `_run()` 里实现业务：枚举用 `sorted_paths()`，读文本用 `read_text_auto()`。
7. 用真实样本跑一次：INI 自动生成、两份日志分开、产物正确。
8. 需要 EXE 时按 `references/pyinstaller.md` 打包，并验证 `.py` 与 `.exe` 行为一致。

## 运行环境

| 场景 | 环境 | 用法 |
| --- | --- | --- |
| 用户未要求 Windows 7 | `base` | `python 脚本.py`；必要时先 `conda activate base` |
| 必须支持 Windows 7 | `build_win7`（Python 3.8） | `conda activate build_win7`；非交互 shell 用 `conda run -n build_win7 python 脚本.py` |

- 未明确说明时一律用 **base** 运行与测试，不要随手新建环境。
- `build_win7` 的创建命令、固定 PyInstaller 5.13 与打包细节见 `references/pyinstaller.md`，此处不重复。
- 不要用 base 打包 Win7 版本：base 通常是 3.11+，产物在 Win7 上无法启动。

## 依赖与版本管理

- 引入第三方依赖前确认必要性，能用标准库就不引第三方；并装进**实际运行该脚本的解释器**：
  - base：`pip install 包名`
  - build_win7：`conda run -n build_win7 pip install 包名`
  - 装错解释器是「明明装了却 import 失败」的最常见原因。
- Win7 场景下依赖必须兼容 Python 3.8。
- 交付时列出新增包名、确切版本与用途（用 `pip show 包名` 核对）；会被二次开发的项目在脚本旁维护 `requirements.txt`（手写直接依赖并固定版本号，不用 `pip freeze` 全量 dump）。
- 升级已交付脚本的依赖属于行为变更：单独说明理由并重跑验证，不顺手升级。

## 日志（固定要求）

- 必须拆成两份，写在脚本/EXE 所在目录：
  - 信息日志 `<脚本名>_info_YYYYmmdd_HHMMSS.log`：只写 INFO；
  - 错误日志 `<脚本名>_error_YYYYmmdd_HHMMSS.log`：写 WARNING 与 ERROR。
- 单个文件超过 10 MB 时切换到新的带时间戳文件；**不清理旧日志**，也不截断、不覆盖，由用户自行处理。
- 脚本名取 `__file__`（.py）或 `sys.executable`（EXE）；文件名必须带时间戳。
- 通过 handler / filter 分流，不要在业务代码里手动写两个文件；`encoding="utf-8"`。
- `pythonw` / `--noconsole` 下 `sys.stdout` 为 `None`，不要挂控制台 handler。
- 第三方库的日志走 root logger，模板默认不接管；排障时另行配置，不要硬塞进这两个文件。

## 同名 INI 配置

- 默认与脚本同名、同目录（`脚本名.ini`），使用 `configparser`。
- 首次运行不存在时生成带中文注释的默认 INI 并停止运行（退出码 0、不处理任何文件），填好后再运行才开工。
- 读取统一走 `read_text_auto()`（`utf-8-sig` → `gb18030`）；带 BOM 的 INI 也能解析。
- 写入用 `encoding="utf-8"`、不带 BOM；不要静默改写已存在的 GB2312 配置。
- 只放随程序固定的内容：脚本目录旁清单文件名、并发数、重试次数、间隔、开关、结果位置默认值。
- 不放每次运行由调用方给出的目录 / 文件。

## 参数来源：命令行 vs INI

| 内容 | 放哪 | 说明 |
| --- | --- | --- |
| 本次要处理的目录或文件 | 命令行位置参数 | 必填；`--only-failed` 场景可省略；不要预填进 INI |
| 脚本目录旁固定的清单 csv / txt | INI | 存文件名，按程序目录解析，不依赖当前工作目录 |
| 并发数、重试、间隔、开关、起始日期 | INI | 默认值应能直接运行 |
| 结果 / 输出位置 | INI，允许命令行覆盖 | 固定默认值放 INI，单次覆盖用参数 |

「传入目录」与「固定清单」同时存在是正常组合：目录走命令行，清单路径走 INI。

```python
parser.add_argument("target", nargs="?", type=Path, default=None, help="本次处理的目录或文件")

manifest = resolve_app_path(config.get(CONFIG_SECTION, "MANIFEST_FILE", fallback=""))
rows = read_lines_auto(manifest)
items = sorted_paths(p for p in args.target.iterdir() if p.is_file())
```

反例：

- 把 `target_dir` / `list_file` 预填进 INI，要求用户每次改配置再运行；
- 缺参数时静默回落到 INI 里的旧值，让上一次的目标继续被处理；
- 用 INI 存「本次运行参数」，下一次运行前必须手工修改。

`--force` / `--yes` / `--only-failed` 等参数语义与完整分工表见 `references/resume-and-cli.md`。

## 运行目录：.py 与 EXE 不同

- `.py`：程序目录是 `__file__` 所在目录。
- EXE：程序目录是 `sys.executable` 所在目录（用 `sys.frozen` 判断）。
- 两者统一用模板 `get_app_dir()` / `get_app_name()`，不要依赖当前工作目录。
- 随包只读资源（图标、模板文件）用 `sys._MEIPASS`；INI、日志、失败清单、产物等可写文件**绝不能**写到 `_MEIPASS`（退出即删）。
- **运行单文件 EXE 前先切到程序目录**：需要运行 / 验证编译为单文件（`--onefile`）的 Python 脚本时，必须先用 `cd /d %~dp0` 切到 EXE 所在目录，再运行 EXE 文件；不要从其他工作目录直接启动。批处理写法：

  ```bat
  cd /d %~dp0
  应用名.exe 参数...
  ```

  `%~dp0` 是批处理文件所在目录（与 EXE 同目录时即 EXE 所在目录），`/d` 允许跨盘符切换；Git Bash 等环境用等价写法 `cd "$(dirname "$0")" && ./应用名.exe`。受限沙箱下不先 `cd` 会因单文件 EXE 解压临时目录的权限问题导致启动失败；INI、日志、随包资源也以 EXE 所在目录为基准，先 `cd` 可避免路径歧义。

## 错误处理

- 顶层 `main()` 只兜底未预期异常：写错误日志并以退出码 1 退出；双击运行场景先 `pause_before_exit()`，不让用户面对闪退。
- 批处理中可预期的单任务失败进失败清单（退出码 2），不中断整批；致命错误立即停止提交新任务。
- 只重试临时性错误，判定与重试语义见 `references/concurrency-retry.md`。
- 禁止 `except Exception: pass`；捕获后至少保留异常类型、消息与出错的文件 / 阶段，不吞上下文。
- 退出码固定沿用模板常量：`0` 全部成功、`1` 致命错误、`2` 部分失败。

## 代码风格与类型约束

- 基准 PEP 8、4 空格缩进；修改已有脚本只改目标行，不整文件重排。
- 公共函数与回调写类型注解（如 `def load_config(path: Path) -> configparser.ConfigParser`）；模块内部小函数可不注。
- Win7 交付物遵守 Python 3.8 语法限制（3.9+ 特性禁用清单见 `references/pyinstaller.md`「Windows 7 代码兼容」）。
- 源文件 UTF-8；读文本统一走 `read_text_auto()`，写文本显式 `encoding="utf-8"`。
- 单个函数明显过长时先拆分职责再实现，不做超长平铺。

## 并发与外部程序

- 默认顺序执行；只有确认 I/O 或 CPU 瓶颈、且并发有收益时才加。
- I/O-bound 用有界 `ThreadPoolExecutor`；CPU-bound 用 `ProcessPoolExecutor` / `multiprocessing`（注意 Windows spawn 与内存峰值）。
- 调用外部程序统一用 `subprocess`，必须检查 timeout、returncode、stdout/stderr；robocopy 退出码 0–7 都算成功。
- 细节与失败语义见 `references/concurrency-retry.md`。

## 测试与验证

- 从零创建：用真实样本完整跑一次（对应「从零创建的步骤」第 7 步），核对 INI 生成、两份日志、产物与退出码。
- 修改已有脚本：至少针对被改动的路径跑一次，并构造一个失败样本验证失败清单与退出码 2 的分支。
- 裁剪模板后必须回归：确认被删功能对应的参数、配置项与日志引用无残留。
- 打包 EXE 后按 `references/pyinstaller.md` 的「打包自检清单」逐项核对 `.py` / `.exe` 行为一致。
- 无法在目标环境验证的项明确写「未验证」及原因、风险（遵循 `AGENTS.md`）。
- 不强制引入测试框架；确需单元测试时才用 pytest，并保持单文件交付形态不变。

## 安全注意事项

- 密钥、token、密码不写入代码、INI、日志、失败清单或示例；需要时用环境变量或由用户自填的 INI 项。
- 调用外部程序用参数列表（`subprocess.run([exe, "-flag", path])`），不拼接未受控字符串、避免 `shell=True`。
- 不执行来源不明的内容：禁止对网络内容或用户输入直接 `exec` / 动态 import。
- 文件删除、覆盖、UNC 边界遵守 `references/data-integrity.md`；高风险批量操作运行前确认，无 tty 时不阻塞（见 `references/resume-and-cli.md`）。
- 日志与失败清单只记录路径与错误摘要，不记录文件正文内容与个人隐私。

## 按需读取

| 场景 | 读取 |
| --- | --- |
| 判断并发 / 进程、调用外部程序、重试、超时 | `references/concurrency-retry.md` |
| Windows 路径、编码、INI、UNC、文件枚举排序 | `references/windows-packaging.md` |
| 打包 EXE、spec、Windows 7 构建环境 | `references/pyinstaller.md` |
| 覆盖、临时文件、清理边界、防重复、产物校验 | `references/data-integrity.md` |
| 断点续传、失败清单、命令行参数（目标走参数、固定清单走 INI）、退出码 | `references/resume-and-cli.md` |
| 模板该读哪几段、如何裁剪交付物 | `references/template-map.md` |

## 修改已有脚本

以本技能作为参考，而不是重建：

1. 先读现有脚本的结构、配置与调用，判断它已经用到了哪些约定。
2. 逐项对照：日志是否分流并带时间戳、INI 是否同名同目录、路径是否区分 .py/EXE、枚举是否 `sorted_paths()`、覆盖是否安全、批处理是否产出失败清单。
3. 参数来源是否符合分工：运行目标走命令行，固定清单与策略项在 INI。
4. 只改不一致的地方；不要为了「对齐规范」重写整个脚本、换库或换输出格式。

## 禁止事项

- `sorted(iterdir())` 字典序排序与 `os.listdir()` 顺序遍历（一律 `sorted_paths()`，见 `references/windows-packaging.md`）。
- `errors="ignore"` 读文本；只用 `gb2312` 读中文文件。
- 把本次运行目标预填进 INI，或缺参数时静默回落 INI 旧值。
- 把 INI、日志、失败清单等可写文件写进 `sys._MEIPASS`。
- `except Exception: pass`；对所有异常无条件重试。
- 用 base 打包 Win7 交付物。
- 交付含未使用函数与配置项的死代码脚本。

## 交付前检查

1. INI 与脚本同名、首次运行能生成，配置项没有多余项，也没有预填运行目标。
2. 本次要处理的目录 / 文件由命令行位置参数传入，缺参数时直接报错，不回落 INI 旧值。
3. 两份日志真的分开写，文件名带时间戳，超过 10 MB 会切换。
4. `.py` 与 EXE 的程序目录一致（都在程序所在目录取 INI 与日志）。
5. 枚举顺序是 `sorted_paths()`；文本读取走 `read_text_auto()`，写入显式 `utf-8`。
6. 覆盖走「临时文件 → 验证 → 替换」；UNC 替换前已备份，没有删除非本任务创建的临时文件。
7. 批处理失败会生成 `failed_*.csv`，退出码为 0 / 1 / 2。
8. 命名符合规则：脚本文件名、日志 / 失败清单前缀、INI 键、命令行参数指同一概念时名称一致。
9. 新增依赖已装进实际运行的解释器，交付说明列出包名、版本与用途。
10. 无密钥或隐私进入代码 / INI / 日志；错误处理与退出码符合「错误处理」节。
