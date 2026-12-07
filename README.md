# jvm-study-demo

JVM 垃圾回收专栏的本地复现仓库。每章放一篇说明和一套可独立编译的小堆脚本，用 JDK 17 自带的 `-Xlog` 跑出 GC 日志，把正文里的步骤和字段对回去。

读者起点：写过 Java、会配 `-Xmx`，看到 GC 日志还只会数停顿秒数。跑完一章之后，应能指出这次回收落在「判死 → 回收 → 还回可用空间」的哪一步，以及停顿落在哪一个字段上。

环境只需要本机 JDK 17。本仓库在 GraalVM CE 17.0.9 上实测通过，`java -version` 能打出 17 即可。GraalVM 在这里只当作 HotSpot JDK 17 运行时。脚本是 `bash`，Windows 用 Git Bash 执行。

## 目录

```
ch-xx/
├── docs/       本章说明
└── scripts/    随文源码、run.sh、跑出来的日志
```

`*.class` 与 `*.log` 不入库。日志由 `run.sh` 当场生成，内存值和毫秒数每次运行都会变，要对的是字段形状。

## 已收录

| 章 | 说明 | 复现 |
|---|---|---|
| 第 1 章 | [一张地图看懂 GC 到底在忙什么](ch-01/docs/一张地图看懂GC到底在忙什么.md) | `ch-01/scripts` |
| 第 2 章 | [堆不是一块，是两条回收路径](ch-02/docs/堆不是一块是两条回收路径.md) | `ch-02/scripts` |
| 第 3 章 | [判断谁还活着：可达性分析与四种引用](ch-03/docs/判断谁还活着：可达性分析与四种引用.md) | `ch-03/scripts` |

第 1 章用 64MB 固定堆分配大量 64KB 短命对象，每 200 次留一个 16KB 活对象，制造「大部分朝生暮死、少量存活」的分布。默认收集器是 G1。

```bash
cd ch-01/scripts
bash run.sh
```

`run.sh` 做的就是这两步：

```bash
javac -encoding UTF-8 GcMapDemo.java
java -Xms64m -Xmx64m -Xlog:gc -cp . GcMapDemo 2>&1 | tee gc.log
```

跑通后，`gc.log` 里应能看到这些字段：

```text
[0.014s][info][gc] Using G1
[0.090s][info][gc] GC(0) Pause Young (Normal) (G1 Evacuation Pause) 22M->1M(64M) 1.796ms
done, held=30
```

`Using G1` 是这次的收集器；`Pause Young` 是只收年轻代；`G1 Evacuation Pause` 是回收动作；`22M->1M(64M)` 是还回来的空间；末尾毫秒数是这次停顿。程序结束打印 `done, held=30`。

## 后续章节

新的一章沿用同一层目录：说明放 `ch-xx/docs/`，可独立编译的类和 `run.sh` 放 `ch-xx/scripts/`。进入该章 `scripts/` 后执行 `bash run.sh`，应能复现正文里的日志字段。
