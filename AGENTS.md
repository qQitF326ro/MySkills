# AGENTS.md
我需要在上面内容的基础上, 重新编写一份 `ChatGPT 桌面端` 全局的 AGENTS.md 
-  例如, 本机在运行编译为单文件的Python脚本, 如果文件位于沙箱范围, 则会提示此错误. `[PYI-13736:ERROR] Could not create temporary directory!`
所以, 位于工作区的exe文件, 在启动前, 需要将 %temp% 和 %tmp% 临时更改到exe文件所在位置.

