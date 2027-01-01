# mc-paper-server

Minecraft Java 服务端：**Paper 26.2**（build 135，需 Java 25）

## 使用方法

打开本仓库的 Codespace，运行一条命令：

```bash
bash /workspaces/mc-paper-server/.devcontainer/start-all.sh
```

它会依次处理（全部幂等，已在运行就跳过）：

1. **Paper 26.2 服务端**（`~/paper-server/`，离线模式/生存/困难/白名单 hyh·yffs·yyq/OP yyq/最大3人/无PVP/禁飞/视距6）
2. **playit.gg 穿透**（用 `~/paper-server/playit-secret` 自动启动 playitd，隧道在 playit.gg 控制台管理）
3. **opusmc-bridge**（`~/opusmc-bridge/`，自动 clone + npm install + 启动，监听 8780，`ALLOW_HOSTS` 限本机）

首次创建 Codespace 时 `.devcontainer/setup.sh`（postCreate）会自动装 Java 25 / Node 18 并完成全部部署。

## opusmc-bridge 对外访问

桥在 Codespace 的 8780 端口，浏览器要能连需要公网地址，二选一：

- **playit 加 http 隧道**（推荐）：playit.gg 控制台 → 本 agent → 添加隧道 → 类型 `http`、端口 `8780`，得到 `https://xxx.serve.playit.gg`；网页 proxy 填 `wss://xxx.serve.playit.gg/ws?host=localhost&port=25565`
- **Codespace 端口设 Public**：浏览器打开 Codespace → PORTS 面板 → 8780 → Port Visibility 改成 Public，用 `https://<codespace名>-8780.app.github.dev/ws?host=localhost&port=25565`

## 手动操作

```bash
cd ~/paper-server
./start.sh          # 启动服务器
tail -f server.log  # 查看日志
cat playit.log      # 查看 playit 授权链接
```

## 注意

- 服务器文件在 Codespace 的 `~/paper-server/`，不在 git 仓库内
- Codespace 删除后数据丢失，重要世界请及时备份
