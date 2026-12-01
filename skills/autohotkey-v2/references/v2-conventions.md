# AutoHotkey v2 约定与迁移要点

仅在编写非平凡脚本、迁移 v1 或排查兼容性问题时读取本文件。优先查阅官方 v2 文档确认具体函数签名。

## 入口骨架

独立脚本必须有明确版本和可捕获的语法错误：

```autohotkey
#Requires AutoHotkey v2.0
#ErrorStdOut "UTF-8"

if (EnvGet("AHK_TESTING") = "1") {
    RunSelfTests()
    ExitApp(0)
}

Main()

Main() {
    ; 初始化、注册热键/定时器或显示 GUI。
}

RunSelfTests() {
    AssertEqual(2 + 2, 4, "arithmetic")
}

AssertEqual(actual, expected, message) {
    if (actual != expected)
        throw Error(message " (expected " String(expected) ", got " String(actual) ")")
}
```

不要机械加入 `#SingleInstance`、`Persistent()`、管理员权限或托盘图标设置；这些行为会改变脚本生命周期或用户环境，应按实际需求选择。

## 常见 v1 到 v2 对照

| v1 写法 | v2 写法 |
| --- | --- |
| `MsgBox, text` | `MsgBox(text)` |
| `FileRead, out, path` | `out := FileRead(path)` |
| `StringReplace, out, in, a, b` | `out := StrReplace(in, a, b)` |
| `SetTimer, Tick, 1000` | `SetTimer(Tick, 1000)` |
| `Hotkey, ^!x, Handler` | `Hotkey("^!x", Handler)` |
| `Gui, Add, Text, ...` | 创建 `Gui()` 对象并调用其方法 |
| `Gosub, Label` | 直接调用函数或传入回调 |
| `IfEqual, a, b` | `if (a = b)` |
| `global x` 到处传值 | 优先用参数、返回值或局部状态 |

v2 赋值使用 `:=`；`=` 与 `!=` 默认不区分大小写，`==` 与 `!==` 区分大小写。函数参数和局部变量默认是局部的，不要恢复 v1 的全脚本变量习惯。

## 表达式与集合

```autohotkey
items := ["alpha", "beta"]

for index, item in items
    FileAppend(index ": " item "`n", "*")

settings := Map(
    "timeout", 15,
    "encoding", "UTF-8"
)

if settings.Has("timeout")
    seconds := settings["timeout"]
```

- 数组使用 `[]`，键值集合优先用 `Map()`。
- 属性不存在时不要依赖自动创建；先 `HasProp()` / `Has()` 或提供默认值。
- 字符串连接使用空格或 ` . ` 均可，但同一文件中保持风格一致。

## 错误处理

`#ErrorStdOut` 不替代运行时错误处理：

```autohotkey
try {
    RunTest()
} catch Error as err {
    FileAppend(
        "Test failed at line " err.Line ": " err.Message "`n",
        "**"
    )
    ExitApp(1)
}
```

- stderr 目标是 `**`，stdout 目标是 `*`。
- 面向用户的 GUI 脚本可在 catch 中显示消息；测试模式应写 stderr 并返回非零码。
- 捕获后不要吞掉原始错误；保留行号、消息和必要的上下文。

## 路径与外部程序

```autohotkey
configPath := A_ScriptDir "\config.ini"

if !FileExist(configPath)
    throw Error("Missing config: " configPath)

Run('"' A_ScriptDir '\tool.exe" --input "' configPath '"', , "Hide")
```

- `A_ScriptDir` 末尾通常没有反斜杠；显式拼接分隔符。
- 不要依赖当前目录；文件对话框或用户参数返回相对路径时，先明确解析基准。
- 对 UNC 路径先检查服务器可达性和慢 I/O；需要超时或并发时不要阻塞 UI 线程。
- 启动外部程序时按 Windows 命令行规则加引号，并检查退出码或等待结果。
- 避免在未确认时以管理员权限运行；AHK 与目标程序权限级别不同会触发 UIPI，导致输入或窗口操作失败。

## GUI、热键与定时器

- GUI 在 v2 中是对象：保存 `Gui()` 实例，使用 `.AddText()`、`.Show()`、`.OnEvent()` 等方法。
- 回调传入函数对象；不要传 v1 的标签字符串。
- 定时器、热键、GUI 和 `OnExit()` 会形成真实或间接副作用；测试模式应在注册前退出。
- 对临时定时器使用合适的周期或负周期语义时，查阅对应 v2 函数文档并用小脚本验证。
- 需要纯函数测试时，把计算与 I/O、窗口、键鼠操作分离。

## 编码与系统兼容

- 新文件默认 UTF-8 with BOM；保留已存在且可正常构建的编码。
- v2 原生使用 Unicode；不要生成 ANSI 专用字符处理逻辑。
- Windows 7 需要保持一致的最低版本与 API 可用性；不得只在本机 Windows 10/11 验证后声称兼容。
- 32 位 AHK 不能加载 64 位进程内 COM 组件，64 位 AHK 也不能加载 32 位组件。
- 高 DPI 环境中涉及坐标、截图或 UI Automation 时，先明确进程 DPI 感知模式并验证坐标基准。

## 无副作用测试

推荐层级：

1. `/Validate`：只加载并检查语法，不执行入口段。
2. 纯函数自测：通过 `AHK_TESTING=1` 或测试入口直接调用，完成即退出。
3. 隔离运行：在测试窗口、临时目录和超时保护下验证键鼠、GUI、文件或进程行为。

不得仅凭“脚本能启动”判断热键、后台常驻和输入模拟安全。测试失败或超时后检查并清理本次启动的进程、窗口和临时资源。
