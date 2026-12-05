#!/bin/sh
set -eu

MODULE_SRC="${DATADOG_NGINX_MODULE_SRC:-/tmp/ngx_http_datadog_module.so}"
MODULE_DST="${DATADOG_NGINX_MODULE_DST:-/usr/lib/nginx/modules/ngx_http_datadog_module.so}"
NGINX_CONF="${NGINX_CONF:-/etc/nginx/nginx.conf}"
DATADOG_AGENT_URL="${DATADOG_AGENT_URL:-http://host.docker.internal:9529}"

fail() {
  echo "nginx datadog instrumentation: $*" >&2
  exit 1
}

require_file() {
  [ -f "$1" ] || fail "required file not found: $1"
}

elf_machine() {
  # ELF e_machine is a little-endian uint16 at byte offset 18.
  od -An -j18 -N2 -tu2 "$1" | tr -d ' '
}

expected_machine_for_arch() {
  case "$(uname -m)" in
    aarch64|arm64) echo 183 ;;
    x86_64|amd64) echo 62 ;;
    *) fail "unsupported nginx runtime architecture: $(uname -m)" ;;
  esac
}

require_file "$MODULE_SRC"
require_file "$NGINX_CONF"
command -v nginx >/dev/null 2>&1 || fail "nginx binary not found"

actual_machine="$(elf_machine "$MODULE_SRC")"
expected_machine="$(expected_machine_for_arch)"
[ "$actual_machine" = "$expected_machine" ] || fail "module architecture does not match runtime: module e_machine=$actual_machine, expected=$expected_machine for $(uname -m)"

if ! nginx -V 2>&1 | grep -q -- '--with-compat'; then
  fail "nginx must be built with --with-compat to load dynamic modules safely"
fi

mkdir -p "$(dirname "$MODULE_DST")"
cp "$MODULE_SRC" "$MODULE_DST"
chmod 0644 "$MODULE_DST"

if ! grep -Eq '^[[:space:]]*load_module[[:space:]]+modules/ngx_http_datadog_module\.so;' "$NGINX_CONF"; then
  tmp="$(mktemp)"
  {
    echo "load_module modules/ngx_http_datadog_module.so;"
    cat "$NGINX_CONF"
  } > "$tmp"
  cat "$tmp" > "$NGINX_CONF"
  rm -f "$tmp"
fi

if ! grep -Eq '^[[:space:]]*datadog_agent_url[[:space:]]+' "$NGINX_CONF"; then
  sed -i "/^[[:space:]]*http[[:space:]]*{/a\\
    datadog_agent_url ${DATADOG_AGENT_URL};\\
    datadog_tracing on;" "$NGINX_CONF"
fi

nginx -t
