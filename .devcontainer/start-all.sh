#!/usr/bin/env bash
# 一键启动：Paper 26.2 服务端 + playit 穿透（幂等，已在运行则跳过）
set -euo pipefail
SERVER_DIR="${1:-$HOME/paper-server}"
cd "$SERVER_DIR"

echo "==== [1/2] Minecraft 服务端 ===="
if pgrep -f paper-26.2 >/dev/null; then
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
if pgrep -x playitd >/dev/null; then
  echo "playit 已在运行，跳过"
else
  sudo nohup playitd >> "$SERVER_DIR/playitd.log" 2>&1 &
  sleep 6
  if pgrep -x playitd >/dev/null; then
    echo "✅ playit 已启动"
  else
    echo "⚠️ playit 启动失败，查看 playitd.log"
  fi
fi

echo "==== 完成 ===="
echo "查看服务器日志: tail -f $SERVER_DIR/server.log"
echo "如需重新获取 playit 授权链接: playit"
