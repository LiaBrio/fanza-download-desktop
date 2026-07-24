# DMM Download Helper - 飞牛(fnOS)Docker 部署镜像
# 方案: Xvfb 虚拟显示 + noVNC 网页远程桌面,运行完整 Electron 应用
#
# 构建上下文应为仓库根目录:
#   docker build -f docker/Dockerfile -t dmm-download-helper .
# 或使用根目录的 docker-compose.yml(context: .)

FROM node:20-bookworm-slim

# ─── 可覆盖版本(升级工具只需改这里)───────────────────────────────────────────
ARG N_M3U8DL_RE_VERSION=v0.3.0-beta
ARG N_M3U8DL_RE_DATE=20241203
ARG SHAKA_PACKAGER_VERSION=v3.4.2

ENV DEBIAN_FRONTEND=noninteractive

# ─── 系统依赖 ─────────────────────────────────────────────────────────────────
# - Chromium/Electron 运行库
# - 虚拟桌面(xvfb / x11vnc / novnc / websockify / openbox / x11-utils)
# - 中日文字体、ffmpeg(HEVC 标签修复需要 ffprobe/ffmpeg)
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates wget xz-utils \
      xvfb x11vnc novnc websockify openbox x11-utils \
      fonts-noto-cjk ffmpeg \
      libnss3 libatk1.0-0 libatk-bridge2.0-0 libcups2 libdrm2 libgtk-3-0 \
      libgbm1 libasound2 libxcomposite1 libxdamage1 libxrandr2 libxkbcommon0 \
      libpango-1.0-0 libxshmfence1 libxfixes3 libglib2.0-0 libdbus-1-3 \
      libcairo2 libatspi2.0-0 \
    && rm -rf /var/lib/apt/lists/*

# ─── N_m3u8DL-RE(下载引擎)────────────────────────────────────────────────────
RUN set -eux; \
    wget -qO /tmp/nm3u8.tar.gz \
      "https://github.com/nilaoda/N_m3u8DL-RE/releases/download/${N_M3U8DL_RE_VERSION}/N_m3u8DL-RE_${N_M3U8DL_RE_VERSION}_linux-x64_${N_M3U8DL_RE_DATE}.tar.gz"; \
    tar -xzf /tmp/nm3u8.tar.gz -C /tmp; \
    install -m 0755 "$(find /tmp -type f -name 'N_m3u8DL-RE' | head -n1)" /usr/local/bin/N_m3u8DL-RE; \
    rm -rf /tmp/nm3u8.tar.gz; \
    N_m3u8DL-RE --version || true

# ─── shaka-packager(解密引擎,默认)────────────────────────────────────────────
RUN set -eux; \
    wget -qO /usr/local/bin/shaka-packager \
      "https://github.com/shaka-project/shaka-packager/releases/download/${SHAKA_PACKAGER_VERSION}/packager-linux-x64"; \
    chmod +x /usr/local/bin/shaka-packager

# ─── 应用本体 ─────────────────────────────────────────────────────────────────
WORKDIR /app
COPY package.json ./
COPY desktop ./desktop
COPY public ./public
# 安装 electron(位于 devDependencies)
RUN npm install --include=dev --no-audit --no-fund

# ─── 启动脚本 ─────────────────────────────────────────────────────────────────
COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# noVNC 网页端口
EXPOSE 6080

ENTRYPOINT ["/entrypoint.sh"]
