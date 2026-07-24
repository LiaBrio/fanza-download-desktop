#!/usr/bin/env bash
# DMM Download Helper 容器启动脚本
# 依次拉起: Xvfb 虚拟屏 -> openbox 窗管 -> x11vnc -> noVNC(websockify) -> Electron
set -euo pipefail

# ─── 可调参数(通过环境变量覆盖)─────────────────────────────────────────────
SCREEN_RESOLUTION="${SCREEN_RESOLUTION:-1440x900x24}"
DISPLAY_NUM="${DISPLAY_NUM:-99}"
NOVNC_PORT="${NOVNC_PORT:-6080}"
VNC_PORT=5900
export DISPLAY=":${DISPLAY_NUM}"

pids=()
cleanup() {
  for pid in "${pids[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
}
trap cleanup EXIT INT TERM

# ─── 1. 虚拟显示 ──────────────────────────────────────────────────────────────
echo "[entrypoint] 启动 Xvfb $DISPLAY ($SCREEN_RESOLUTION)"
Xvfb "$DISPLAY" -screen 0 "$SCREEN_RESOLUTION" -nolisten tcp &
pids+=($!)

# 等待 Xvfb 就绪
for _ in $(seq 1 30); do
  if xdpyinfo -display "$DISPLAY" >/dev/null 2>&1; then break; fi
  sleep 0.3
done

# ─── 2. 窗口管理器(让弹窗/webview 正常显示)──────────────────────────────────
echo "[entrypoint] 启动 openbox"
openbox &
pids+=($!)

# ─── 3. VNC 服务 ──────────────────────────────────────────────────────────────
echo "[entrypoint] 启动 x11vnc(端口 $VNC_PORT)"
x11vnc_args=(-display "$DISPLAY" -forever -shared -rfbport "$VNC_PORT" -noxdamage -quiet)
if [ -n "${VNC_PASSWORD:-}" ]; then
  mkdir -p /root/.vnc
  x11vnc -storepasswd "$VNC_PASSWORD" /root/.vnc/passwd >/dev/null 2>&1
  x11vnc_args+=(-rfbauth /root/.vnc/passwd)
  echo "[entrypoint] VNC 已启用密码保护"
else
  x11vnc_args+=(-nopw)
  echo "[entrypoint] 警告: VNC 无密码,请勿将 6080 暴露到公网"
fi
x11vnc "${x11vnc_args[@]}" &
pids+=($!)

# ─── 4. noVNC 网页入口 ────────────────────────────────────────────────────────
echo "[entrypoint] 启动 noVNC 网页(http://<host>:${NOVNC_PORT}/vnc.html)"
websockify --web=/usr/share/novnc "$NOVNC_PORT" "localhost:${VNC_PORT}" &
pids+=($!)

# ─── 5. Electron 应用(前台运行,容器生命周期与之绑定)────────────────────────
echo "[entrypoint] 启动 Electron 应用"
cd /app
exec npx electron desktop/main.cjs \
  --no-sandbox \
  --disable-gpu \
  --use-gl=swiftshader \
  --disable-dev-shm-usage
