#!/usr/bin/env bash
# 一键启动：Paper 26.2 服务端 + playit 穿透（幂等，已在运行则跳过）
set -euo pipefail
SERVER_DIR="${1:-$HOME/paper-server}"
cd "$SERVER_DIR"

echo "==== [1/2] Minecraft 服务端 ===="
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

echo "==== [2/2] playit 穿透 ===="
# 1) 确保守护进程在跑
if pgrep -x playitd >/dev/null; then
  echo "playitd 已在运行"
else
  sudo nohup playitd >> "$SERVER_DIR/playitd.log" 2>&1 &
  sleep 6
  pgrep -x playitd >/dev/null && echo "✅ playitd 已启动" || echo "⚠️ playitd 启动失败，查看 playitd.log"
fi

# 2) 检查是否已授权（有 secret 就直接用；没有则在 tmux 里挂一个持久 exchange 等你 claim）
SECRET=$(playit secret-path 2>/dev/null | tr -d '\r')
if [ -n "$SECRET" ] && [ -f "$SECRET" ]; then
  echo "✅ playit 已授权，tunnel 会由 playitd 自动连接"
else
  echo "ℹ️ 尚未授权，正在 tmux 中启动 claim（进程会脱离 SSH 持续等待）..."
  CODE=$(playit claim generate 2>/dev/null | tr -d '[:space:]')
  tmux new-session -d -s playit_claim "playit claim exchange $CODE --wait 0 2>&1 | tee $SERVER_DIR/claim.log" 2>/dev/null \
    || tmux new-session -d -s playit_claim "bash -c 'playit claim exchange $CODE --wait 0 2>&1 | tee $SERVER_DIR/claim.log; exec bash'"
  sleep 5
  echo "----------------------------------------"
  echo "👉 请到 playit.gg 输入代码完成授权: $CODE"
  echo "   链接: $(playit claim url "$CODE" --name paper-26.2 2>/dev/null | tr -d '\r')"
  echo "----------------------------------------"
fi

echo "==== 完成 ===="
echo "查看服务器日志: tail -f $SERVER_DIR/server.log"
