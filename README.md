# mc-paper-server

Minecraft Java 服务端：**Paper 26.2**（build 135，需 Java 25）

## 使用方法

创建/重启本仓库的 GitHub Codespace，`postCreateCommand` 会自动执行 `.devcontainer/setup.sh`：

1. 安装 OpenJDK 25
2. 下载并校验 `paper-26.2-135.jar`（SHA-256 校验）
3. 接受 EULA
4. 后台启动服务端（`~/paper-server/`，日志 `server.log`）
5. 安装 playit.gg 客户端并启动，日志中会输出 claim 授权链接，打开授权后在 [playit.gg 控制台](https://playit.gg) 添加 Minecraft 类型隧道（默认端口 25565）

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
