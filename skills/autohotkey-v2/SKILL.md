---
name: autohotkey-v2
description: "Create, modify, review, debug, test, or migrate AutoHotkey (.ahk) scripts. Use for every AHK automation task and generate AutoHotkey v2 by default."
metadata:
  short-description: Create and test AutoHotkey v2 scripts
---

# AutoHotkey v2

新建 `.ahk` 文件一律使用 AutoHotkey v2。处理现有脚本时先识别版本；不得把 v1 与 v2 语法静默混写，也不要在用户未要求时把局部修复扩大成整脚本迁移。

通用协作纪律（先读后改、最小修改、文件系统安全、输出与自检）遵循用户级 `AGENTS.md`，本技能只规定 AHK v2 专属细则，冲突时以本技能为准。

权威文档：

- AutoHotkey v2：<https://www.autohotkey.com/docs/v2/index.htm>
- `#ErrorStdOut`：<https://www.autohotkey.com/docs/v2/lib/_ErrorStdOut.htm>
- 命令行开关：<https://www.autohotkey.com/docs/v2/Scripts.htm#cmd>

## 本机解释器

- 路径：`C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe`（写作时 2.0.30；同目录 `AutoHotkey.exe` 是指向它的软链接）。
- 调用一律写绝对路径，不依赖 PATH、文件关联或默认打开方式。
- 32 位系统改用同目录 `AutoHotkey32.exe`；`scripts/Test-Ahk.ps1` 会按系统架构选择，并优先使用上面的标准路径。

## `#ErrorStdOut`（创建脚本时必须加）

创建 AHK 脚本时，需要 `#ErrorStdOut`：把任何阻止脚本运行的语法错误发送到标准错误（stderr），而不是显示一个对话框。

```autohotkey
#Requires AutoHotkey v2.0
#ErrorStdOut "UTF-8"
```

### 语法

```autohotkey
#ErrorStdOut Encoding
```

**Encoding（参数）**

- 类型：字符串。
- 如果省略，默认为 CP0（系统默认的 ANSI 代码页）。
- 否则请指定编码字符串，指示如何对输出进行编码。例如 `#ErrorStdOut UTF-8` 会把错误信息编码为 UTF-8 再发送到 stderr。
- 无论捕获输出的程序是什么，都必须支持 UTF-8；在某些情况下可能需要配置为期望 UTF-8。
- 这个参数不是表达式，但可以用引号括起来（可以是 `'单引号'` 或 `"双引号"`）。

### 备注

- 如果脚本中没有指定该指令，则会在对话框中显示语法错误。
- 错误写入 **stderr**，而不是 stdout；命令行和高级编辑器往往会同时显示这些信息。
- 由于必须把 `#ErrorStdOut` 指令添加到脚本中，通常最好让编辑器统一用命令行开关 `/ErrorStdOut` 启动任何 AutoHotkey 脚本（开关可写 `/ErrorStdOut`，也可写 `/ErrorStdOut=UTF-8` 指定编码）。
- 该指令只覆盖"阻止脚本运行的语法错误"；运行时异常仍需 `try` / `catch` 处理。

### 捕获输出

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut "My Script.ahk" 2>&1 | more
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut "My Script.ahk" 2>"Syntax-Error Log.txt"
```

实测：语法错误时进程退出码为 2，stderr 内容形如 `文件 (行号) : ==> 错误信息`。

写法约定：

- 独立脚本固定写 `#ErrorStdOut "UTF-8"`（显式编码并加引号），放在 `#Requires` 之后、其余代码之前。
- `#Include` 片段不要各自重复声明；由实际入口脚本或测试脚本负责设置。
- 不要用弹窗、`MsgBox` 或吞掉错误的方式掩盖语法问题。

## 文件结构

- 指令区固定顺序：`#Requires AutoHotkey v2.0` → `#ErrorStdOut "UTF-8"` → `#SingleInstance` 等全局指令（按需）→ `#Include` → 自动执行段（`AHK_TESTING` 分支与 `Main()` 调用）→ 函数定义。
- 独立脚本自包含优先；公共片段拆成 `#Include` 文件，以 `A_ScriptDir` 为基准（如 `#Include A_ScriptDir "\lib\helpers.ahk"`），不依赖工作目录。
- `#Include` 片段不重复声明 `#Requires` / `#ErrorStdOut`，由实际入口脚本负责（与上文写法约定一致）。
- 随脚本分发的数据文件放脚本旁 `lib\` / `assets\` 子目录；可写产物（日志、输出）放脚本目录或其子目录，不放系统目录。
- 入口骨架直接复用 [assets/script-template.ahk](assets/script-template.ahk)，按任务删除不需要的示例。

## 命名规则

- 函数 `PascalCase`（与 v2 内置函数一致）：`RunSelfTests()`、`AssertEqual()`。
- 变量 `camelCase`：`configPath`、`secondsLeft`；常量 `UPPER_SNAKE`。
- 回调 / 事件处理器用 `On` 前缀或动词开头：`OnClose`、`HandleHotkey()`；布尔判断函数用 `Is` / `Has` 开头。
- 不使用 v1 式 `Label:` 标签与 `Gosub` 目标命名；热键回调一律函数对象。
- 同一文件内风格保持一致；修改已有脚本时沿用其命名风格（遵循最小修改）。

## 热键与热字符串

- 热键写法 `^!x:: Handle()`；需要窗口限定时用 `#HotIf WinActive("...")` 收窄生效范围，不写全局劫持。
- 热字符串 `::btw::by the way`；选项（如 `:c:` 区分大小写、`?` 词内触发）按官方文档确认后使用。
- 新增热键 / 热字符串前先检查与系统及常用软件快捷键的冲突；冲突且必须使用时向用户说明覆盖关系。
- 测试模式（`AHK_TESTING=1`）下不注册真实热键 / 热字符串；常驻脚本用 `OnExit()` 注销与清理。
- 输入模拟类热键先确认目标窗口焦点，避免误发到无关窗口。

## GUI

- v2 中 GUI 是对象：`myGui := Gui()`，控件用 `.AddText()` / `.AddEdit()` / `.AddButton()`，显示用 `.Show()`。
- 事件绑定 `.OnEvent("Close", OnClose)` 等一律传函数对象，不传 v1 标签字符串。
- 涉及坐标、截图、UI Automation 时先明确进程 DPI 感知模式（见 [references/v2-conventions.md](references/v2-conventions.md)）。
- GUI 不吞异常：消息循环中的错误同样走 `try` / `catch` 留痕。

## 错误处理

- 语法错误由 `#ErrorStdOut` 捕获（见上文）；运行时异常一律 `try` / `catch Error as err`，不让对话框接管。
- `catch` 中保留 `err.Message` / `err.Line` 上下文，写 stderr（测试模式）或日志 / GUI 提示（交付模式），并以非零码退出。
- 不空吞错误（`catch` 后什么都不做）；面向用户的脚本可在 `catch` 中提示，但同一错误仍要留痕。
- 示例见 [references/v2-conventions.md](references/v2-conventions.md)「错误处理」。

## 日志

- 单次运行的小工具：错误与关键进度写 stderr（`FileAppend(msg "`n", "**")`），不弹窗。
- 批处理与常驻脚本在脚本目录写日志：`<脚本名>_run_YYYYMMDD_HHMMSS.log`，UTF-8；时间戳用 `FormatTime(, "yyyyMMdd_HHmmss")` 生成。
- 日志至少包含时间、动作对象、结果；错误要带 `err.Line` 与 `err.Message`。
- 不把 `MsgBox` 当作日志或错误通道；测试模式下日志走 stderr 以便 helper 捕获。

## 依赖与库

- 优先自包含；确需复用才拆 `#Include` 片段（见「文件结构」）。
- 使用第三方 AHK 库前确认其兼容 v2（大量社区库仅支持 v1）；记录来源 URL 与版本号。
- 不把第三方库整段粘贴进脚本；引用路径以 `A_ScriptDir` 为基准。
- 库文件随脚本放在 `lib\` 子目录，交付时一并说明。

## 安全注意事项

- 输入模拟（键鼠、剪贴板覆盖）与窗口操作只在确认目标后执行；测试模式一律禁用或隔离（见「测试契约」）。
- 不自动请求管理员权限；AHK 与目标程序权限级别不同会触发 UIPI，导致输入或窗口操作失败（见 [references/v2-conventions.md](references/v2-conventions.md)）。
- 修改注册表、启动项、系统配置前先取得用户确认并写明影响范围。
- 密钥、token 不硬编码进脚本或写入日志。
- 不静默执行来源不明的 AHK 脚本或下载内容；批量删除 / 覆盖类自动化遵循 `AGENTS.md` 文件系统安全条款。

## 编写与修改

1. 先检查文件头、`#Requires`、编码、`#Include`、入口段、热键/定时器及可能产生的外部副作用。
2. 新建独立脚本时，在文件顶部附近写入（详见上一节）：

   ```autohotkey
   #Requires AutoHotkey v2.0
   #ErrorStdOut "UTF-8"
   ```

3. 修改脚本时保留其既有结构和命名；若缺失 `#ErrorStdOut`，为独立脚本补上，为 `#Include` 片段则在实际入口或测试脚本中设置。
4. 默认使用 UTF-8 with BOM，以稳定保存中文和兼容 Windows 编辑器；已有文件使用其他编码时，不要在无关修改中擅自转码。
5. 使用 v2 函数与表达式语法；不要生成 `MsgBox, ...`、`SetTimer, ...`、`Gui, Add, ...`、`Gosub`、旧式标签回调等 v1 写法。
6. 路径默认以 `A_ScriptDir`、明确配置值或调用方参数为基准，不依赖启动时的 `A_WorkingDir`。支持 UNC 时显式处理网络不可用、慢响应和路径不存在。
7. 对外部程序、文件和输入模拟增加失败分支；不要在测试模式中发送真实按键、点击、剪贴板覆盖或破坏性文件操作。
8. Windows 7 兼容要求存在时，避免仅较新 Windows 支持的 API，并在目标系统验证；不要假定 32 位脚本可以调用 64 位程序接口。

涉及非平凡语法、v1 迁移、GUI、COM、异步回调或异常处理时，先读 [references/v2-conventions.md](references/v2-conventions.md)。

## 禁止事项（v1 写法集中清单）

- 命令式调用：`MsgBox, ...`、`SetTimer, ...`、`Gui, Add, ...`、`Hotkey, ...`、`FileRead, ...`、`StringReplace, ...`。
- `Gosub` / `Return` 式标签跳转与 `Label::` 热键标签回调。
- 用 `=` 做赋值（一律 `:=`）；全脚本变量假设（v2 函数内默认局部）。
- 空吞错误、用弹窗掩盖错误、测试模式注册真实热键。
- 依赖 `A_WorkingDir` 解析文件路径。
- 完整 v1 → v2 对照表见 [references/v2-conventions.md](references/v2-conventions.md)。

## 测试契约

`#ErrorStdOut` 只负责把阻止脚本启动的语法错误写入 stderr，并抑制错误对话框；运行时异常仍需在代码中 `try` / `catch` 并显式写入 stderr。

默认先做无副作用加载验证：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\Administrator\.agents\skills\autohotkey-v2\scripts\Test-Ahk.ps1" -ScriptPath ".\target.ahk"
```

该 helper 默认使用 `C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe`（可用 `-AutoHotkeyPath` 覆盖），以 `/Validate /ErrorStdOut=UTF-8` 加载脚本但不执行入口段，捕获 stdout/stderr 并返回 AHK 的退出码。语法失败时先读取 stderr 中的行号和原因，再修复；不得通过弹出对话框隐藏测试错误。

不依赖 helper 时，也可直接用命令行开关验证：

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /Validate /ErrorStdOut "target.ahk"
```

只有确实需要运行行为测试时才使用：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\Administrator\.agents\skills\autohotkey-v2\scripts\Test-Ahk.ps1" -ScriptPath ".\target.ahk" -Mode Run -TimeoutSeconds 15
```

行为测试应遵守以下约束：

1. helper 会设置 `AHK_TESTING=1`；脚本应在注册真实热键、启动 UI、模拟输入或进入常驻循环前处理该变量。
2. 自测只覆盖纯函数、数据转换和无副作用分支，完成或失败后调用 `ExitApp()`。
3. catch 中把错误写入 stderr，例如 ``FileAppend(err.Message "`n", "**")``，并以非零码退出。
4. 默认超时 15 秒；超时会终止本次启动的 AHK 进程，防止定时器、GUI 消息循环或热键脚本挂住测试。
5. 若行为测试可能点击、输入、改文件、改注册表或操作真实应用，先隔离环境并取得所需授权；权限不明确时只运行 `/Validate`。

## 提交前自检清单

- [ ] `#Requires AutoHotkey v2.0` 与 `#ErrorStdOut "UTF-8"` 位于实际入口顶部区域，`#Include` 片段未重复声明。
- [ ] 无 v1 写法（逐条对照「禁止事项」与 [references/v2-conventions.md](references/v2-conventions.md) 对照表）。
- [ ] 命名符合「命名规则」，文件结构符合指令区顺序。
- [ ] 热键 / 热字符串已查冲突；测试模式未注册真实热键与输入模拟。
- [ ] `/Validate` 退出码为 0，stderr 无语法错误；运行过行为测试时超时、异常和清理路径均已验证。
- [ ] 错误与日志未使用弹窗通道；外部依赖（`#Include` / 库）来源与版本已记录。
- [ ] 最终说明实际执行的检查、未执行的原因及仍需目标环境验证的部分。
