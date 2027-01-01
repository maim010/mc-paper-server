#!/usr/bin/env bash
# 一键启动：Paper 26.2 服务端 + playit 穿透 + opusmc-bridge（幂等，已在运行则跳过）
set -euo pipefail
SERVER_DIR="${1:-$HOME/paper-server}"
BRIDGE_DIR="$HOME/opusmc-bridge"
BRIDGE_REPO="https://github.com/maim010/opusmc-bridge.git"
BRIDGE_PORT=8780
cd "$SERVER_DIR"

echo "==== [1/3] Minecraft 服务端 ===="
if pgrep -f "paper-26.2-13" >/dev/null; then
  echo "MC 服务端已在运行，跳过"
else
  [ -f eula.txt ] || echo "eula=true" > eula.txt
  LINES=$(wc -l < server.log 2>/dev/null || echo 0)
  nohup ./start.sh >> server.log 2>&1 &
  echo "启动中，等待就绪（最多180秒）..."
  OK=0
  for i in $(seq 1 90); do
    if tail -n +"$((LINES+1))" server.log 2>/dev/null | grep -qE 'Done \('; then
      OK=1; break
    fi
    sleep 2
  done
  if [ "$OK" = "1" ]; then
    echo "✅ 服务器已就绪"
  else
    echo "⚠️ 180秒内未检测到 Done，请查看 server.log"
    tail -10 server.log
  fi
fi

echo "==== [2/3] playit 穿透 ===="
# 1) 确保守护进程在跑（优先用本地保存的 secret 文件，权限600，不入库）
SECRET_FILE="$SERVER_DIR/playit-secret"
if pgrep -x playitd >/dev/null; then
  echo "playitd 已在运行"
elif [ -f "$SECRET_FILE" ]; then
  sudo nohup playitd --secret "$(cat "$SECRET_FILE")" >> "$SERVER_DIR/playitd.log" 2>&1 &
  sleep 10
  pgrep -x playitd >/dev/null && echo "✅ playitd 已用已保存的 secret 启动" || echo "⚠️ playitd 启动失败，查看 playitd.log"
else
  echo "ℹ️ 无 secret 文件，先挂 claim 流程"
  CODE=$(playit claim generate 2>/dev/null | tr -d '[:space:]')
  echo "👉 到 playit.gg 输入代码授权: $CODE"
  echo "   或打开: $(playit claim url "$CODE" --name paper-26.2 2>/dev/null | tr -d '\r')"
  # exchange 拿到 secret 后保存到文件（需已装 tmux；没有则前台运行）
  if command -v tmux >/dev/null; then
    tmux new-session -d -s playit_claim "bash -c 'playit claim exchange $CODE --wait 0 2>&1 | tee $SERVER_DIR/claim.log; exec bash'"
  else
    sudo apt-get install -y -qq tmux >/dev/null 2>&1 && tmux new-session -d -s playit_claim "bash -c 'playit claim exchange $CODE --wait 0 2>&1 | tee $SERVER_DIR/claim.log; exec bash'"
  fi
fi

echo "==== [3/3] opusmc-bridge（网页 WebSocket ↔ MC 桥）===="
mkdir -p "$BRIDGE_DIR"
# 1) 拉代码（首次浅克隆，之后 fast-forward 更新）
if [ ! -d "$BRIDGE_DIR/.git" ]; then
  git clone --depth 1 "$BRIDGE_REPO" "$BRIDGE_DIR" >/dev/null 2>&1 || {
    rm -rf "$BRIDGE_DIR"; git clone --depth 1 "$BRIDGE_REPO" "$BRIDGE_DIR" >/dev/null; }
else
  (cd "$BRIDGE_DIR" && git pull -q --ff-only 2>/dev/null) || true
fi
# 2) 装依赖（GitHub 依赖偶尔抽风，重试3次）
if [ ! -d "$BRIDGE_DIR/node_modules/ws" ] || [ ! -d "$BRIDGE_DIR/node_modules/minecraft-protocol" ]; then
  for i in 1 2 3; do
    (cd "$BRIDGE_DIR" && npm install --no-audit --no-fund >npm-install.log 2>&1) && break
    echo "npm install 第$i次失败，重试..."; sleep 5
  done
fi
# 3) 启动（pid 文件判活）
BPID_FILE="$BRIDGE_DIR/bridge.pid"
if [ -f "$BPID_FILE" ] && kill -0 "$(cat "$BPID_FILE")" 2>/dev/null; then
  echo "bridge 已在运行 (pid $(cat "$BPID_FILE"))，跳过"
else
  cd "$BRIDGE_DIR"
  PORT="$BRIDGE_PORT" HOST=0.0.0.0 ALLOW_HOSTS="localhost,127.0.0.1" \
    nohup node server.js >> bridge.log 2>&1 &
  echo $! > "$BPID_FILE"
  sleep 6
  if grep -q "bridge listening" bridge.log 2>/dev/null; then
    echo "✅ bridge 已启动: ws://0.0.0.0:$BRIDGE_PORT/ws（只允许连本机 MC）"
  else
    echo "⚠️ bridge 疑似未就绪，查看 $BRIDGE_DIR/bridge.log"; tail -5 bridge.log
  fi
fi

echo "==== 完成 ===="
echo "MC 日志:    tail -f $SERVER_DIR/server.log"
echo "bridge 日志: tail -f $BRIDGE_DIR/bridge.log"
