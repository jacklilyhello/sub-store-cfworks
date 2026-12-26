#!/usr/bin/env bash
# CI 构建准备脚本：拉取上游 Sub-Store 后端源码 + 前端源码，构建前端，内联静态资源。
# 本地也可以运行（需已装 node/npm）。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

# ============ 1. 拉取上游 Sub-Store 后端源码 ============
UPSTREAM_BACKEND_REPO="https://github.com/sub-store-org/Sub-Store.git"
UPSTREAM_BACKEND_DIR="$ROOT/Sub-Store"

# 防御：清理可能由缓存/上次构建残留的目录，避免 clone 报 "already exists"
rm -rf "$UPSTREAM_BACKEND_DIR"

echo "[prepare] 克隆上游 Sub-Store 后端源码..."
BACKEND_SHA=$(tr -d '\r\n' < "$ROOT/.upstream-sha")
[[ "$BACKEND_SHA" =~ ^[0-9a-f]{40}$ ]] || { echo "Invalid backend SHA"; exit 1; }
git init -q "$UPSTREAM_BACKEND_DIR"
git -C "$UPSTREAM_BACKEND_DIR" remote add origin "$UPSTREAM_BACKEND_REPO"
git -C "$UPSTREAM_BACKEND_DIR" fetch --depth 1 origin "$BACKEND_SHA"
git -C "$UPSTREAM_BACKEND_DIR" checkout --detach FETCH_HEAD
test "$(git -C "$UPSTREAM_BACKEND_DIR" rev-parse HEAD)" = "$BACKEND_SHA"

# 记录上游 SHA，供同步工作流比对
git -C "$UPSTREAM_BACKEND_DIR" rev-parse HEAD > "$ROOT/.upstream-sha"
echo "[prepare] 上游后端 SHA: $(cat "$ROOT/.upstream-sha")"

# ============ 2. 拉取前端源码 ============
UPSTREAM_FRONTEND_REPO="https://github.com/sub-store-org/Sub-Store-Front-End.git"
UPSTREAM_FRONTEND_DIR="$ROOT/Sub-Store-Front-End"

# 防御：清理残留目录
rm -rf "$UPSTREAM_FRONTEND_DIR"

echo "[prepare] 克隆上游 Sub-Store 前端源码..."
FRONTEND_SHA=$(tr -d '\r\n' < "$ROOT/.upstream-fe-sha")
[[ "$FRONTEND_SHA" =~ ^[0-9a-f]{40}$ ]] || { echo "Invalid frontend SHA"; exit 1; }
git init -q "$UPSTREAM_FRONTEND_DIR"
git -C "$UPSTREAM_FRONTEND_DIR" remote add origin "$UPSTREAM_FRONTEND_REPO"
git -C "$UPSTREAM_FRONTEND_DIR" fetch --depth 1 origin "$FRONTEND_SHA"
git -C "$UPSTREAM_FRONTEND_DIR" checkout --detach FETCH_HEAD
test "$(git -C "$UPSTREAM_FRONTEND_DIR" rev-parse HEAD)" = "$FRONTEND_SHA"

# 记录前端上游 SHA，供同步工作流比对
git -C "$UPSTREAM_FRONTEND_DIR" rev-parse HEAD > "$ROOT/.upstream-fe-sha"
echo "[prepare] 上游前端 SHA: $(cat "$ROOT/.upstream-fe-sha")"

# ============ 3. 安装前端依赖并构建 ============
echo "[prepare] 安装前端依赖（pnpm）..."
cd "$UPSTREAM_FRONTEND_DIR"

# 设置前端默认 API 地址为官方默认（不做同源自动连接，避免暴露订阅）
# 前端必须由用户在 URL 里显式带 ?api=https://域名/密码 指定后端地址（密码路径即鉴权）
if [ -f ".env.production" ]; then
  cp .env.production .env.production.bak 2>/dev/null || true
fi
cat > .env.production <<'EOF'
# 官方默认 API 地址（用户部署后需在 URL 里显式指定自己的后端，见 README）
ENV = 'production'
VITE_API_URL = 'https://sub.store'
EOF

echo "[prepare] 构建前端..."
PM=$(node -p "require('./package.json').packageManager")
[[ "$PM" =~ ^pnpm@[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Unsupported package manager"; exit 1; }
npx --yes "$PM" install --frozen-lockfile
npx --yes "$PM" build

# ============ 4. 拷贝前端产物到 frontend-dist ============
rm -rf "$ROOT/frontend-dist"
mkdir -p "$ROOT/frontend-dist"
cp -r "$UPSTREAM_FRONTEND_DIR/dist/"* "$ROOT/frontend-dist/"

# ============ 5. 内联为 frontend-assets.js ============
cd "$ROOT"
node scripts/build-frontend.mjs

echo "[prepare] 完成。前端产物已内联到 src/frontend-assets.js"
