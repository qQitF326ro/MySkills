# Windows 运行、路径与编码

适用范围：脚本在 Windows 下运行、涉及中文文本、文件枚举排序、多进程或打包 EXE 时使用。打包细节见 `references/pyinstaller.md`。

## 入口保护与多进程

- 涉及 multiprocessing 或打包 EXE 时，执行逻辑必须放在 `if __name__ == "__main__":` 之后。
- 不要在模块 import 阶段创建进程；worker 必须能被重新导入。
- 打包后加 `multiprocessing.freeze_support()`（在调用 `main()` 之前）。
- 子进程数量受控，避免 EXE 递归启动自身。

需同时验证 `.py` 与 `.exe` 在以下方面行为一致：程序目录、同目录 INI、日志、临时目录、`subprocess`、multiprocessing、第三方库资源。

## 运行目录（.py / EXE 不同）

- `.py`：`Path(__file__).resolve().parent`。
- EXE：`Path(sys.executable).resolve().parent`，用 `sys.frozen` 判断。
- 读取脚本同级文件（INI、日志、失败清单）一律以此目录为基准，不依赖当前工作目录。
- 程序名同样区分来源：`.py` 用 `__file__`，EXE 用 `sys.executable`；由程序名派生的 logger 名不要带点号（脚本名含 `v1.0` 时会形成 logger 层级）。

## 文件枚举与排序（必须与资源管理器一致）

枚举顺序决定结果顺序（图片序列、页码），固定为：

- 数字段按**数值**比较：`img2.jpg` 排在 `img10.jpg` 之前；
- 其余部分不区分大小写；
- 数值相同时用原字符串做 tiebreak，保证结果稳定可复现；
- Windows 调 `shlwapi.StrCmpLogicalW`，非 Windows 或 API 不可用时退回等价的纯 Python 实现。

禁止：

```python
sorted(source_dir.iterdir())        # 字典序：img10 排在 img2 之前
for path in source_dir.iterdir():   # 依赖文件系统返回顺序，不稳定
os.listdir(source_dir)              # 同上
```

正确：

```python
for path in sorted_paths(source_dir.iterdir()):
    ...
```

实现位置：`assets/template.py` 的 `explorer_sort_key()` / `sorted_paths()`（单文件 EXE 需要自包含，因此内置于模板）。

验证：对 `["img10.jpg", "img2.jpg", "img1.jpg", "IMG3.jpg", "a1b10.txt", "a1b2.txt"]` 排序，结果应为 `a1b2.txt, a1b10.txt, img1.jpg, img2.jpg, IMG3.jpg, img10.jpg`。

## INI 配置

配置文件默认与脚本同名 `脚本名.ini`，使用 `configparser`。

- INI 只放随程序固定的内容：脚本目录旁清单文件名、并发、重试、间隔、开关、结果默认位置；
- 每次运行传入的目标目录 / 文件走命令行位置参数，不写进 INI，也不要预填成默认值；
- 读取统一走 `read_text_auto()`（`utf-8-sig` → `gb18030`）；带 BOM 也能解析；
- 写入明确 `encoding="utf-8"`，不写 BOM；
- 不要把已存在的 GB2312 配置静默改写为 UTF-8；确需改写时保持原编码或先备份；
- 配置不存在时生成带中文注释的默认 INI 并停止运行。

## 控制台与编码

- 文本读取 `utf-8-sig`（兼容带与不带 BOM）→ `gb18030`；不要只用 `gb2312`；
- 不要用 `errors="ignore"` 掩盖编码问题，可能静默丢数据；
- 控制台是另一件事：Windows 中文控制台通常是 GBK / cp936，`print` 中的 ✓、emoji、生僻字会触发 `UnicodeEncodeError`；启动时用 `sys.stdout.reconfigure(encoding="utf-8", errors="replace")`（先判空）；
- `pythonw.exe` / `--noconsole` 下 `sys.stdout` 与 `sys.stderr` 都是 `None`，此时必须跳过控制台 handler，否则 logging 写入时报错。

## UNC 与长路径

- 判断网络路径不能只看开头是不是 `\\`：`\\?\C:\...`（长路径前缀）与 `\\.\...`（设备命名空间）都是本地路径；
- 超过 255 字符时使用 `\\?\` 前缀，UNC 需写成 `\\?\UNC\server\share\...`；
- UNC 路径下不删除文件，替换前先备份到脚本所在目录（见 `references/data-integrity.md`）。

## 打包

默认按**单文件**（`--onefile`）打包；完整约定、spec 骨架与 Windows 7 构建环境见 `references/pyinstaller.md`。
