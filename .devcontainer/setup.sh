#!/usr/bin/env bash
# Codespace 自动安装 Paper 26.2 服务端
set -euo pipefail

SERVER_DIR="$HOME/paper-server"
LOG="$SERVER_DIR/server.log"
PAPER_VERSION="26.2"
PAPER_BUILD=135
PAPER_JAR="paper-${PAPER_VERSION}-${PAPER_BUILD}.jar"
PAPER_SHA256="ef3dbc68b013deafdbbee3bebf1ba351671ebcda94a8f136809b7532d5ba2fe1"

echo "==== [1/5] 安装 Java 25 (Paper ${PAPER_VERSION} 要求) ===="
sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq openjdk-25-jre-headless curl
java -version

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

echo "==== [4/5] 后台启动 Minecraft 服务端 ===="
nohup ./start.sh > "$LOG" 2>&1 &
echo "等待服务器就绪（最多 180 秒）..."
for i in $(seq 1 90); do
  if grep -qE 'Done \(' "$LOG" 2>/dev/null; then
    break
  fi
  sleep 2
done
echo "---- server.log 最后 30 行 ----"
tail -30 "$LOG" || true

echo "==== [5/5] 安装并启动 playit.gg 内网穿透 ===="
curl -fsSL https://packages.playit.gg/install.sh | sudo bash
nohup playit > "$SERVER_DIR/playit.log" 2>&1 &
sleep 8
echo "---- playit.log（请在其中找到 claim 授权链接并打开授权）----"
cat "$SERVER_DIR/playit.log" || true

echo "==== 全部完成 ===="
