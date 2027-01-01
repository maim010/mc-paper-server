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

桥在 Codespace 的 8780 端口。**推荐：Codespace 端口设 Public**（实测可用，浏览器网页直接连）：

> 注意：GitHub 公开的 REST API 端点不可用（404），必须用 gh CLI；且端口要先注册进转发表。
> 在**你自己电脑**（装了 gh，`gh auth login` 过）执行：

```bash
gh codespace ports forward 8780:8780 -c <codespace名>     # 注册（命令会挂住，Ctrl+C 后已生效）
gh codespace ports visibility 8780:public -c <codespace名> # 设公开，免登录
```

**Codespace 重启后端口会退回 private，需重新跑这两条。** 也可以在浏览器打开 Codespace 的 PORTS 面板里手动把 8780 改成 Public。

验证（应返回 ok）：`curl https://<codespace名>-8780.app.github.dev/healthz`

opusMC 网页 proxy 填：

```
wss://<codespace名>-8780.app.github.dev/ws?host=localhost&port=25565
```

备用方案：playit 加 http 隧道指向 8780（Codespace 重启不丢配置，但免费域名可能变）。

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
