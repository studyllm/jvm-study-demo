#!/usr/bin/env bash
# 第 2 章随文脚本：同一小堆跑出四条日志，对回 Eden → Survivor → Old 和 Full GC。
# 用法：cd scripts && bash run.sh
set -euo pipefail
cd "$(dirname "$0")"

HEAP="-Xms64m -Xmx64m -XX:+UseParallelGC -XX:NewRatio=2"

javac -encoding UTF-8 PromotionDemo.java FullGcDemo.java

java $HEAP -Xlog:gc* -cp . PromotionDemo > age-default.log 2>&1
java $HEAP -Xlog:gc=info,gc+age=debug -cp . PromotionDemo > age-threshold.log 2>&1
java $HEAP -XX:MaxTenuringThreshold=1 -Xlog:gc* -cp . PromotionDemo > age-threshold1.log 2>&1
java $HEAP -Xlog:gc* -cp . FullGcDemo > full-gc.log 2>&1

python - <<'PY'
import re, sys

def read(name):
    return open(name, encoding="utf-8").read()

default = read("age-default.log")
threshold = read("age-threshold.log")
threshold1 = read("age-threshold1.log")
full = read("full-gc.log")
ok = True

def check(cond, msg):
    global ok
    print(("PASS " if cond else "FAIL ") + msg)
    ok = ok and cond

young = re.search(
    r"PSYoungGen: \d+K\((\d+)K\)->\d+K\(\d+K\) Eden: (\d+)K\(\d+K\)->0K\(\d+K\) From: 0K\((\d+)K\)->(\d+)K",
    default,
)
check("Using Parallel" in default, "默认场景收集器是 Parallel")
check(young is not None, "GC(0) 清空 Eden，From 从 0 接住存活对象")
if young:
    capacity, eden, survivor, copied = map(int, young.groups())
    check(capacity == eden + survivor, "PSYoungGen %dK = Eden %dK + 一个 Survivor %dK" % (capacity, eden, survivor))
    check(copied > 0, "From 接住了 %dK" % copied)

olds = [(int(a), int(b)) for a, b in re.findall(r"ParOldGen: (\d+)K\(\d+K\)->(\d+)K", default)]
check(len(olds) >= 4 and olds[0][1] > olds[0][0], "默认场景第一次 Young GC 发生晋升")
if len(olds) >= 4:
    steps = [b - a for a, b in olds[:4]]
    check(max(steps) < 64, "默认动态阈值下前四次晋升只有几 KB：%s" % steps)

ages = [(int(gc), int(new), int(mx)) for gc, new, mx in re.findall(
    r"GC\((\d+)\).*new threshold (\d+) \(max threshold (\d+)\)", threshold)]
check(len(ages) >= 10 and all(mx == 15 for _, _, mx in ages), "max threshold 始终是 15")
if ages:
    first = next(new for gc, new, _ in ages if gc == 0)
    reached_one = any(new == 1 for _, new, _ in ages)
    decreasing = all(ages[i][1] <= ages[i - 1][1] for i in range(1, len(ages)))
    check(first >= 6 and reached_one and decreasing, "new threshold 从 %d 降到 1" % first)

jump = re.search(
    r"GC\(0\) ParOldGen: 0K\(\d+K\)->(\d+)K\(\d+K\).*?GC\(1\) ParOldGen: \d+K\(\d+K\)->(\d+)K",
    threshold1,
    re.S,
)
check(jump is not None, "门槛为 1 时能读到 GC(0)/GC(1) 的 ParOldGen")
if jump:
    after0, after1 = map(int, jump.groups())
    check(after0 < 64 and after1 - after0 >= 512, "GC(1) 晋升从 %dK 跳到 %dK" % (after0, after1))

check("Pause Young (Allocation Failure)" in full, "Full 场景先有分配失败触发的 Young GC")
check("Pause Young (System.gc())" in full and "Pause Full (System.gc())" in full, "System.gc() 先收年轻代，再出现 Pause Full")
sys.exit(0 if ok else 1)
PY

echo "已生成 age-default.log / age-threshold.log / age-threshold1.log / full-gc.log"
