# 模板结构地图：assets/template.py

适用范围：新建或大幅修改脚本、需要复用 `assets/template.py` 时使用。模板约 1300 行，**不需要通读**：先用本表定位，再只读相关小节。

重新定位小节（行号会随模板演进漂移，以 banner 名称为准）：

```text
grep -n "^# " assets/template.py
```

## 小节索引

| # | 小节 banner | 行（约） | 主要内容 | 什么时候需要 |
| --- | --- | --- | --- | --- |
| 1 | 常量 | 59–81 | `TEXT_ENCODINGS`、`LOG_MAX_BYTES`、`BACKUP_SUBDIR`、失败清单列名、`EXIT_OK/FATAL/PARTIAL_FAILURE` | 所有脚本 |
| 2 | 程序路径与名称 | 83–117 | `get_app_dir()`、`get_app_name()`、`APP_DIR`、`APP_NAME`、logger 名去点号 | 所有脚本；决定 INI / 日志 / 产物落在哪 |
| 3 | 路径工具 | 118–235 | `is_network_path()`、`explorer_sort_key()`、`sorted_paths()`（含纯 Python 回退） | 枚举任何文件时 |
| 4 | 默认配置 | 236–279 | `DEFAULT_CONFIG`、`CONFIG_COMMENTS`、各配置项语义（不含本次运行目标） | 决定 INI 里保留哪些配置 |
| 5 | 配置文件 | 281–336 | `_write_default_config()`、`ConfigCreatedError`、`load_config()` | 读同名 INI、首次运行生成配置 |
| 6 | 文本读取 | 338–379 | `read_text_auto()`、`read_lines_auto()` | 读 txt / csv / INI / 清单 |
| 7 | 日志 | 380–561 | `InfoOnlyFilter`、`SizeRollingTimestampHandler`、`get_console_stream()`、`setup_logging()` | 所有脚本；`--noconsole` 场景必看 |
| 8 | Retry | 562–690 | `is_transient()`、`should_retry()`、`retry()`（含 WinError 32/33） | 确认存在临时性失败时 |
| 9 | 失败清单 | 691–802 | `FailureRecord`、`write_failure_report()`、`latest_failure_report()`、`load_failure_report()`、`select_items_by_failure_report()` | 批处理；配合 `--only-failed` |
| 10 | 并发 | 803–892 | `run_concurrently()`：有界线程池、失败即停止提交 | 仅 I/O-bound 且确认有收益时 |
| 11 | 文件替换与临时文件安全 | 893–999 | `backup_file()`、`atomic_replace()`、`remove_own_temp_file()` | 覆盖 / 替换 / UNC / 清理临时文件 |
| 12 | 配置读取辅助函数 | 1000–1051 | `get_positive_int()`、`get_non_negative_float()`、`get_bool()` | 从 INI 取值并校验 |
| 13 | 交互确认与命令行参数 | 1052–1114 | `confirm()`（无 tty 不阻塞）、`build_arg_parser()`（位置参数 target + 选项） | 需要位置参数 target 与 `--force` / `--yes` / `--only-failed` |
| 14 | 业务入口 | 1115–1246 | `_run()`：读配置 → 取命令行目标 → 枚举 → 处理 → 写失败清单 → 返回退出码；含 TODO 占位 | 每个脚本都要改这里 |
| 15 | 顶层错误处理 | 1247–1296 | `pause_before_exit()`、`main()`：顶层异常 → 退出码 1 | 双击运行 / 打包 EXE |

## 按任务选读

| 任务 | 需要读的小节 |
| --- | --- |
| 任意新建脚本 | 1、2、4/5、6、7、12、13、14、15，以及第 3 节的 `sorted_paths()`（参数来源见 `references/resume-and-cli.md`） |
| 文件批处理 | 再加 9；枚举用 3；覆盖 / 替换用 11 |
| 需要并发 | 再加 10（先读 `references/concurrency-retry.md` 判断是否值得并发） |
| 需要重试 | 再加 8（先确认错误是否为临时性） |
| 覆盖 UNC / 网络路径 | 再加 11（`backup_file`、`allow_direct_overwrite`） |
| 改动模板本身 | 全读；改完用真实样本脚本回归一次再交付 |

## 裁剪规则：交付物不等于模板全文

模板是可运行骨架，交付脚本必须按实际需求裁剪，不要整文件复制：

- 顺序执行就删掉 `THREAD_COUNT` 配置项与线程池分支，改为直接循环；
- 不需要 retry 就删掉 `@retry` 装饰器与 `RETRY_COUNT` / `RETRY_INTERVAL` 配置项；
- 删掉示例配置项（`MANIFEST_FILE`，不需要固定清单时）与 `_run()` 里的 TODO 占位；运行目标由命令行位置参数传入，不要改成 INI 配置项；
- **不要删**：`read_text_auto()` 的唯一入口地位、双日志分流、退出码约定、批处理的失败清单；
- 保留单一入口（`_run()` / `main()`），不要留下未使用的函数与配置项——死代码会变成误配置的来源；
- 裁剪后按 SKILL.md「交付前检查」逐条核对脚本本身。
