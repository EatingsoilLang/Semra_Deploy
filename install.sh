#!/bin/sh
set -eu
cd "$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
command -v docker >/dev/null 2>&1 || { echo 'Install and start Docker Desktop first.' >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo 'Docker is not running.' >&2; exit 1; }
docker compose version >/dev/null
[ "$(docker info --format '{{.OSType}}')" = linux ] || { echo "A Linux container runtime is required." >&2; exit 1; }
version=$(tr -d '\r\n' < VERSION)
case "$(docker info --format '{{.Architecture}}')" in
  aarch64|arm64) arch=arm64 ;;
  x86_64|amd64) arch=amd64 ;;
  *) echo 'This release supports Linux AMD64 and ARM64 containers.' >&2; exit 1 ;;
esac
if [ ! -f .env ]; then
  if docker volume inspect "${COMPOSE_PROJECT_NAME:-semra-demo}_metadata" >/dev/null 2>&1; then
    echo 'Existing database volume found. Restore its .env before starting; no data was changed.' >&2
    exit 1
  fi
  cp .env.example .env
fi
umask 077
for key in SEMRA_POSTGRES_PASSWORD SEMRA_META_PASSWORD SEMRA_INTERNAL_TOKEN; do
  if ! grep -Eq "^${key}=.+" .env; then
    secret=$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')
    awk -v key="$key" -v value="$secret" '
      BEGIN {found=0}
      $0 ~ "^" key "=" {$0=key "=" value; found=1}
      {print}
      END {if (!found) print key "=" value}
    ' .env > .env.tmp
    mv .env.tmp .env
  fi
done
chmod 600 .env
asset="semra-${version}-linux-${arch}.tar.gz"
base="https://github.com/EatingsoilLang/Semra_Deploy/releases/download/${version}"
mkdir -p .release-cache
fetch_asset() {
  if curl --fail --silent --show-error --location --retry 2 --connect-timeout 20 "$base/$1" -o "$2"; then return 0; fi
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    gh release download "$version" --repo EatingsoilLang/Semra_Deploy --pattern "$1" --output "$2" --clobber
  elif command -v python3 >/dev/null 2>&1; then
    python3 ./download-release.py "$version" "$1" "$2"
  else
    curl --fail --location --retry 3 --connect-timeout 20 "$base/$1" -o "$2" || {
      echo 'For a private repository, install GitHub CLI and run gh auth login with an authorized account.' >&2
      return 1
    }
  fi
}
fetch_asset SHA256SUMS .release-cache/SHA256SUMS
cmp -s SHA256SUMS .release-cache/SHA256SUMS || { echo "Release checksums differ from this deployment revision; update the repository first." >&2; exit 1; }
expected=$(awk -v file="$asset" '$2 == file {print $1}' .release-cache/SHA256SUMS)
[ -n "$expected" ] || { echo 'Release checksum is missing for this architecture.' >&2; exit 1; }
hash_file() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}';
  else shasum -a 256 "$1" | awk '{print $1}'; fi
}
if [ ! -f ".release-cache/$asset" ] || [ "$(hash_file ".release-cache/$asset")" != "$expected" ]; then
  echo "Downloading protected runtime: $version ($arch)"
  fetch_asset "$asset" ".release-cache/$asset.part"
  [ "$(hash_file ".release-cache/$asset.part")" = "$expected" ] || { echo 'Checksum mismatch; archive was not loaded.' >&2; exit 1; }
  mv ".release-cache/$asset.part" ".release-cache/$asset"
fi
docker load --input ".release-cache/$asset"
docker compose up -d web
port=${SEMRA_WEB_PORT:-$(sed -n 's/^SEMRA_WEB_PORT=//p' .env | tr -d '\r' | tail -1)}
port=${port:-5173}
ready=false
for attempt in $(seq 1 90); do
  if curl --fail --silent "http://127.0.0.1:$port/api/v1/model/status" >/dev/null 2>&1; then ready=true; break; fi
  sleep 2
done
if [ "$ready" != true ]; then
  docker compose logs --tail 50 api web
  echo 'Startup did not become ready. Inspect docker compose logs.' >&2
  exit 1
fi
echo "Ready: http://127.0.0.1:$port"
echo 'Configure your model, datasource, and business domain in the web console.'
