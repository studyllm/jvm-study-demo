#!/usr/bin/env bash
# 第 1 章随文脚本：JDK 17 小堆跑出 Young GC，把一行日志对回「判死 → 回收 → 还空间」。
# 用法：cd scripts && bash run.sh
set -euo pipefail
cd "$(dirname "$0")"

javac -encoding UTF-8 GcMapDemo.java
java -Xms64m -Xmx64m -Xlog:gc -cp . GcMapDemo 2>&1 | tee gc.log
