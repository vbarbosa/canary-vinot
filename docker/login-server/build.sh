#!/usr/bin/env bash
# Gera a imagem vinot/login-server:local (serviço "login" do compose em ../).
# Fonte: upstream opentibiabr/login-server no commit fixado abaixo + patches desta pasta (em ordem).
# Uso: docker/login-server/build.sh [--tag nome:tag]
# Depois: cd docker && docker compose up -d --no-deps login   (não recria o servidor do jogo)
set -euo pipefail

UPSTREAM_URL="https://github.com/opentibiabr/login-server.git"
UPSTREAM_COMMIT="2612930de4d97123a397f8f2cd0d5f784094af40"   # improve: add structured errors... (#33)
TAG="vinot/login-server:local"
[[ "${1:-}" == "--tag" && -n "${2:-}" ]] && TAG="$2"

AQUI="$(cd "$(dirname "$0")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git -C "$TMP" init -q src
git -C "$TMP/src" fetch -q --depth 1 "$UPSTREAM_URL" "$UPSTREAM_COMMIT"
git -C "$TMP/src" checkout -q FETCH_HEAD

for p in "$AQUI"/patches/*.patch; do
  echo "aplicando $(basename "$p")"
  git -C "$TMP/src" apply --whitespace=nowarn "$p"
done

docker build \
  --label "vinot.login-server.upstream=$UPSTREAM_COMMIT" \
  --label "vinot.login-server.patches=$(cd "$AQUI/patches" && ls *.patch | tr '\n' ' ')" \
  -f "$TMP/src/docker/Dockerfile" -t "$TAG" "$TMP/src"
echo "imagem pronta: $TAG"
