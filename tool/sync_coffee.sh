#!/usr/bin/env bash
# Re-syncs vendored coffee.h and coffee.wasm from the sibling ../coffee repo.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
COFFEE_DIR="${1:-${ROOT_DIR}/../coffee}"

SRC_HEADER="${COFFEE_DIR}/dist/coffee.h"
SRC_WASM="${COFFEE_DIR}/build/bindings_wasm/coffee.wasm"

if [[ ! -f "${SRC_HEADER}" ]]; then
  echo "Error: missing ${SRC_HEADER} (run 'make amalgamate' in ${COFFEE_DIR})" >&2
  exit 1
fi

if [[ ! -f "${SRC_WASM}" ]]; then
  echo "Error: missing ${SRC_WASM} (run 'make wasm' in ${COFFEE_DIR})" >&2
  exit 1
fi

mkdir -p "${ROOT_DIR}/third_party/coffee" "${ROOT_DIR}/assets"
cp "${SRC_HEADER}" "${ROOT_DIR}/third_party/coffee/coffee.h"
cp "${SRC_WASM}" "${ROOT_DIR}/assets/coffee.wasm"

echo "Synced:"
ls -lh "${ROOT_DIR}/third_party/coffee/coffee.h" "${ROOT_DIR}/assets/coffee.wasm"
