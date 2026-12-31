#!/usr/bin/env bash
# 应用服务器配置（幂等）。必须在服务器停止时运行！
set -euo pipefail
SERVER_DIR="${1:-$HOME/paper-server}"
mkdir -p "$SERVER_DIR"
cd "$SERVER_DIR"
touch server.properties

set_prop() {
  local key="$1" val="$2"
  if grep -qE "^${key}=" server.properties; then
    sed -i "s|^${key}=.*|${key}=${val}|" server.properties
  else
    echo "${key}=${val}" >> server.properties
  fi
}

# 离线模式 / 生存 / 困难 / 白名单 / 人数上限3 / 无PVP / 非极限 / 禁止飞行
set_prop online-mode false
set_prop gamemode survival
set_prop difficulty 3                  # 3 = 困难
set_prop whitelist true
set_prop max-players 3
set_prop pvp false
set_prop hardcore false
set_prop allow-flight false
set_prop view-distance 6
set_prop simulation-distance 6
set_prop broadcast-console-to-ops true # 控制台消息广播给OP
set_prop hide-online-players false     # 不隐藏在线玩家列表

# OP: yyq 权限等级4（离线模式固定 UUID）
if [ ! -f ops.json ] || ! grep -q '"yyq"' ops.json; then
cat > ops.json <<'EOF'
[
  {
    "uuid": "ced68141-7c3e-324a-9180-6d5d731a1532",
    "name": "yyq",
    "level": 4,
    "bypassesPlayerLimit": false
  }
]
EOF
fi

# 白名单: hyh, yffs, yyq（离线模式固定 UUID）
if [ ! -f whitelist.json ] || ! grep -q '"hyh"' whitelist.json; then
cat > whitelist.json <<'EOF'
[
  {"uuid": "13acc258-1adb-32db-ad36-cc8583935f77", "name": "hyh"},
  {"uuid": "36176a11-f8e4-3da5-88fd-1216b8c82b28", "name": "yffs"},
  {"uuid": "ced68141-7c3e-324a-9180-6d5d731a1532", "name": "yyq"}
]
EOF
fi

echo "==== 当前生效配置 ===="
grep -E "^(online-mode|gamemode|difficulty|whitelist|max-players|pvp|hardcore|allow-flight|view-distance|simulation-distance|broadcast-console-to-ops|hide-online-players)=" server.properties
echo "==== ops.json ===="; cat ops.json
echo "==== whitelist.json ===="; cat whitelist.json
