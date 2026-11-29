# HU_PROTOCOL —— root 通道协议（relay / hu）

提权成功后，exploit 会在 **root 上下文**里 fork 出一个常驻 relay 进程，监听一个
**抽象 UNIX 域套接字**；用户态的 `hu` 客户端连上去发命令，relay 以 uid=0 执行并回传输出。
这就是本项目「任意进程都能以 root 干活」的通道。

## 1. 端点

| 项 | 值 |
| --- | --- |
| 地址族 | `AF_UNIX`（抽象命名空间，不落文件系统） |
| 名称 | **`wlz_hu_v3`** |
| 服务端 | relay 进程（exploit 在 root 上下文 fork，`relay.c`） |
| 客户端 | `repro/bin/hu`（`hu.c`） |
| 生命周期 | 跟随 relay 进程；**重启即失效**，需要重新提权 |

抽象地址的写法（C）：

`~c
struct sockaddr_un sun = {0};
sun.sun_family = AF_UNIX;
sun.sun_path[0] = 0;                          /* 抽象命名空间 */
memcpy(sun.sun_path + 1, "wlz_hu_v3", 9);     /* 注意长度不含结尾 \0 */
connect(fd, (struct sockaddr *)&sun, offsetof(struct sockaddr_un, sun_path) + 1 + 9);
`~

## 2. 帧格式

连接建立后由**客户端先发** 1 字节 mode：

| mode | 含义 | 后续载荷 |
| --- | --- | --- |
| `'C'` | 执行一条命令 | `u32 len`（小端，≤ 65536）+ `len` 字节命令字符串（不含结尾 \0） |
| `'T'` | 交互式 tty | `uint16 ws[2]` = {rows, cols}，缺省 `{24, 80}` |

服务端读到命令后：`hkip_safe_fork()` 起会话 → 执行 → 把 stdout/stderr 以流式回写 →
连接关闭即会话结束。命令长度超过 65536 会被直接拒绝（`e2`）。

### 时序（命令模式）

`~
client                          relay (uid=0)
  | -- connect(wlz_hu_v3) --------> |
  | -- 'C' ------------------------> |
  | -- u32 len --------------------> |
  | -- cmd bytes ------------------> |
  | <------------------------------ "R"        （会话已起）
  | <------------------------------ stdout/stderr ...
  | <------------------------------ EOF
`~

## 3. 客户端用法

`~bash
# 单条命令
/data/local/tmp/hu -c id

# 从文件执行整段脚本（推荐的复杂命令方式：绕开 adb 丢引号）
adb push myscript.sh /data/local/tmp/myscript.sh
/data/local/tmp/hu -f /data/local/tmp/myscript.sh

# 交互式 shell
/data/local/tmp/hu -t
`~

> 为什么有 `-f`：Windows 版 adb 传参时会吃掉引号，多行/带引号的命令几乎无法安全传递。
> 把脚本 push 上去再 `hu -f` 执行，就完全不依赖引号。

## 4. 与 su 的关系

| 通道 | 前置条件 | 适用阶段 |
| --- | --- | --- |
| `hu -c / hu -f` | 只需 relay 在（提权后立刻可用） | **刚提权、还没装 Magisk 时** |
| `su -c` | 需要 Magisk 已安装且授权 | Magisk 装好之后（日常） |

两者都是 uid=0，但 `su` 依赖 magiskd；`hu` 依赖 relay。脚本在 Magisk 安装阶段一律走 `hu`。

## 5. 会话身份

| 参数 | 值 | 说明 |
| --- | --- | --- |
| `SVC_SID` | 73 | 使用 init 的静态 SELinux sid（全权限） |
| `SVC_CTX_NAME` | off | 不改进程上下文名 |
| `SVC_FINAL_INIT` | 1 | worker 自任 relay，不再 fork（避开 HKIP 的 fork 限制） |

## 6. 排错

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| `hu: cannot open /dev/.hagisk_dev/su.cmd` | 抽象 socket 连不上，回落到文件通道且文件不存在 | relay 没起来 / 本 boot 已打过一次链 → 重启重跑 |
| `hu` 卡住无输出 | relay 会话 fork 失败 | 看 `/data/local/tmp/exp.log`；改用 `SVC_FINAL_INIT=1` 的稳定配置 |
| 命令超长被拒 | > 65536 字节 | 拆成脚本文件用 `-f` |

源码位置：`lion-port/src/targets/EBG-AN00/relay.c`（服务端）、`hu.c`（客户端）。
