#!/usr/bin/env bash
# Codespace 自动安装 Paper 26.2 服务端（幂等，可重复执行）
set -euo pipefail

SERVER_DIR="$HOME/paper-server"
LOG="$SERVER_DIR/server.log"
PAPER_VERSION="26.2"
PAPER_BUILD=135
PAPER_JAR="paper-${PAPER_VERSION}-${PAPER_BUILD}.jar"
PAPER_SHA256="ef3dbc68b013deafdbbee3bebf1ba351671ebcda94a8f136809b7532d5ba2fe1"

echo "==== [1/6] 安装 Java 25 (Paper ${PAPER_VERSION} 要求) ===="
if ! command -v java >/dev/null || ! java -version 2>&1 | grep -qE 'version "(2[5-9]|[3-9][0-9])'; then
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq openjdk-25-jre-headless curl
fi
java -version
# opusmc-bridge 需要的 Node.js 与 tmux/git
if ! command -v node >/dev/null || [ "$(node -v | sed 's/v\([0-9]*\).*/\1/')" -lt 18 ]; then
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq nodejs npm tmux git
fi
node -v

echo "==== [2/5] 下载 Paper ${PAPER_VERSION} build ${PAPER_BUILD} ===="
mkdir -p "$SERVER_DIR"
cd "$SERVER_DIR"
if [ ! -f "$PAPER_JAR" ]; then
  curl -fsSL -o "$PAPER_JAR" \
    "https://fill-data.papermc.io/v1/objects/${PAPER_SHA256}/${PAPER_JAR}"
fi
echo "${PAPER_SHA256}  ${PAPER_JAR}" | sha256sum -c -

echo "==== [3/5] 接受 EULA ===="
echo "eula=true" > eula.txt

cat > start.sh <<'EOF'
#!/usr/bin/env bash
cd "$(dirname "$0")"
exec java -Xms2G -Xmx4G \
  -XX:+UseG1GC -XX:MaxGCPauseMillis=200 -XX:+ParallelRefProcEnabled \
  -XX:MaxMetaspaceSize=256M -XX:+AlwaysPreTouch \
  -jar paper-26.2-135.jar --nogui
EOF
chmod +x start.sh

echo "==== [4/5] 应用服务器配置（离线/生存/困难/白名单/OP 等）===="
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if pgrep -f "$PAPER_JAR" >/dev/null; then
  echo "服务端正在运行，先优雅停止以应用配置..."
  pkill -f "$PAPER_JAR" || true
  for i in $(seq 1 30); do pgrep -f "$PAPER_JAR" >/dev/null || break; sleep 2; done
fi
bash "$SCRIPT_DIR/configure.sh" "$SERVER_DIR"

echo "==== [5/5] 安装并启动 playit.gg + 启动服务端 ===="
if ! command -v playitd >/dev/null; then
  curl -fsSL https://packages.playit.gg/install.sh | sudo bash -s -- -y
fi
bash "$SCRIPT_DIR/start-all.sh" "$SERVER_DIR"

echo "==== 全部完成 ===="
