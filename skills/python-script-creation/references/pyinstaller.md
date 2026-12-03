# PyInstaller 打包（默认单文件）

适用范围：需要把 Python 脚本交付为独立 EXE，或需要为 Windows 7 构建时使用。Windows 路径与编码约定见 `references/windows-packaging.md`。

## 打包形态：默认单文件

**默认 `--onefile`。** 只有用户明确要求「单目录 / 不要单文件 / 启动快点」时才用 `--onedir`。

| 形态 | 何时用 | 代价 |
| --- | --- | --- |
| `--onefile`（默认） | 交付单文件、放 U 盘、发邮件 | 每次启动解压到 `%TEMP%\_MEIxxxxx`，启动慢；杀软逐个扫描，易误报；Win7 上更慢 |
| `--onedir` | 明确要求；依赖体积大、启动速度敏感、需要现场替换 DLL / 模型 | 交付物是目录，需整体拷贝，不能只发 exe |

不要因为体积或启动速度就擅自改成 `--onedir`：两种形态的资源加载路径不同，属于交付内容变更。

## 资源路径：EXE 里没有脚本目录

单文件模式下运行时 `__file__` 指向解压出来的临时目录，随包资源要用 `sys._MEIPASS`：

```python
import sys
from pathlib import Path


def resource_path(relative: str) -> Path:
    """读取随包资源：源码运行用脚本目录，EXE 用解压目录。"""
    if getattr(sys, "frozen", False):
        base = Path(getattr(sys, "_MEIPASS", Path(sys.executable).parent))
    else:
        base = Path(__file__).resolve().parent
    return base / relative
```

区分两类路径，不要混用：

- **随包只读资源**（模型、图标、模板）：用 `resource_path()`；
- **用户可写文件**（INI、日志、失败清单、输出）：用 `get_app_dir()`，绝不能写到 `_MEIPASS`（退出即删）。

## 可复用 spec 骨架

把 `build.spec` 放项目根目录，用 `pyinstaller build.spec --clean --noconfirm` 构建。显式写死资源清单，比命令行参数更容易维护与复查。

```python
# -*- mode: python ; coding: utf-8 -*-
from PyInstaller.utils.hooks import collect_all

APP_NAME = "批量重命名"
ENTRY = "batch_rename.py"

datas = [("assets/模板.xlsx", "assets")]
binaries = []
hiddenimports = []

for package in ("pikepdf",):
    d, b, h = collect_all(package)
    datas += d
    binaries += b
    hiddenimports += h

a = Analysis(
    [ENTRY],
    pathex=[],
    binaries=binaries,
    datas=datas,
    hiddenimports=hiddenimports,
    excludes=["tkinter", "matplotlib", "pytest"],
    noarchive=False,
)
pyz = PYZ(a.pure)
exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    name=APP_NAME,
    console=True,      # 无控制台需求时改 False，注意 sys.stdout 会变成 None
    upx=False,         # 关闭 UPX：杀软误报与个别 DLL 损坏
    onefile=True,      # 默认单文件；改成 False 即单目录
    icon="assets/app.ico",
)
```

要点：`console=False` 后日志只能写文件；`upx=False` 降低误报；`--clean --noconfirm` 避免旧缓存造成「改完没变化」的假象；带数据文件的包优先用 `collect_all`，不要手写一堆 `--hidden-import` 逐个试。

## Windows 7 构建环境

目标机是 Windows 7 时，构建解释器必须是 Python 3.8：

```text
conda activate build_win7                       # 交互式 shell
conda run -n build_win7 python --version        # 非交互 shell / 脚本里
conda create -n build_win7 python=3.8 -y        # 环境不存在时创建
conda run -n build_win7 pip install pyinstaller==5.13   # 版本固定 5.13
conda run -n build_win7 pip install 包名               # 其他依赖同样装进该环境
conda run -n build_win7 pyinstaller build.spec --clean --noconfirm
```

规则：

- 只有明确要求支持 Win7 时才使用 `build_win7`；未要求时用 base，不要改动该环境。
- PyInstaller 固定 **5.13**，不要升级到 6.x（对 Win7 / Python 3.8 的支持情况不同）。
- 第三方依赖必须兼容 Python 3.8，且装在 `build_win7` 里；装在 base 会打不进去。
- 先在 build_win7 里运行 `.py` 确认可用，再打包，避免「代码没问题但环境不对」。

## Windows 7 代码兼容

- Python 版本上限 **3.8**；
- 不要用 3.9+ 语法 / API：`dict1 | dict2`、`str.removeprefix()`、`math.lcm()`、`Path.is_relative_to()`、`match` 语句、`functools.cache`；
- 运行依赖 `api-ms-win-crt-*`：目标机需装 VC++ 2015-2019 运行库，或随包携带对应 DLL；
- 单文件在 Win7 上首次解压更慢、更易被杀软拦截，必要时加白名单。

## 打包自检清单

运行 / 验证单文件 EXE 前，先按 SKILL.md「运行目录」的要求 `cd /d %~dp0` 切到 EXE 所在目录，再运行 EXE；受限沙箱下从其他工作目录直接启动会因解压临时目录的权限问题导致启动失败。

`.py` 与 `.exe` 行为必须一致，逐项验证：

```text
1. 从资源管理器双击、从命令行、从其他工作目录启动，三种方式行为一致
2. 同目录 INI：首次运行生成、二次运行读取正常
3. 双日志写到 EXE 所在目录，INFO 与 WARNING/ERROR 分流正确，中文不乱码
4. 临时目录、失败清单 failed_*.csv 出现在 EXE 所在目录
5. subprocess 调用外部程序正常（打包后 cwd 与 PATH 会变化）
6. multiprocessing / ProcessPoolExecutor 不出现递归启动
7. 第三方库资源（模型、字典、字体）能加载，EXE 里没有相对路径假设
8. --noconsole 形态下异常仍写入错误日志，不弹窗、不静默退出
9. 在目标机实机运行（Win7 项目必须在 Win7 上跑一次）
10. 记录产物体积与 SHA256：certutil -hashfile dist\应用名.exe SHA256
```

构建产物与源码分离：`dist/`、`build/`、中间产物不要混入交付目录。
