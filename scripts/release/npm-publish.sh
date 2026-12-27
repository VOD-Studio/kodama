#!/bin/sh
# 对一个 npm 打包好的 tarball 做 dry-run 或发布。发布可重跑:同名同版本已存在则跳过。
# 用法: npm-publish.sh <包.tgz> <dry-run|publish>
# dry-run 不需要凭据；正式发布由 npm CLI 使用 GitHub Actions OIDC 认证。
set -e
TGZ=$(cd "$(dirname "${1:?usage: npm-publish.sh <pkg.tgz> <dry-run|publish>}")" && pwd)/$(basename "$1")
MODE=${2:?usage: npm-publish.sh <pkg.tgz> <dry-run|publish>}
NAME=$(tar -xzOf "$TGZ" package/package.json | node -p "JSON.parse(require('fs').readFileSync(0,'utf8')).name")
VERSION=$(tar -xzOf "$TGZ" package/package.json | node -p "JSON.parse(require('fs').readFileSync(0,'utf8')).version")

# npm 的来源证明(provenance)要求 repository 与构建仓库一致,缺失会在上传时才报 E422,这里提前拦下
REPO_URL=$(tar -xzOf "$TGZ" package/package.json | node -p "(JSON.parse(require('fs').readFileSync(0,'utf8')).repository||{}).url||''")
case "$REPO_URL" in
  *github.com/VOD-Studio/kodama*) ;;
  *)
    echo "$NAME@$VERSION 的 package.json 缺少指向 VOD-Studio/kodama 的 repository.url(当前: '$REPO_URL')" >&2
    exit 1
    ;;
esac

case "$MODE" in
  dry-run)
    echo "dry-run: $NAME@$VERSION"
    npm publish "$TGZ" --dry-run --ignore-scripts --access public
    ;;
  publish)
    if npm view "$NAME@$VERSION" version >/dev/null 2>&1; then
      echo "$NAME@$VERSION 已发布,跳过"
      exit 0
    fi
    npm publish "$TGZ" --ignore-scripts --access public --provenance
    ;;
  *)
    echo "未知模式: $MODE" >&2
    exit 2
    ;;
esac
