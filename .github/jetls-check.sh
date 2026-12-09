#!/usr/bin/env bash
# Entry files for `jetls check` (hint+). JETLS follows top-level `include()`.
# Same files as CI (.github/workflows/CI.yml, job jetls).
#
#   ./.github/jetls-check.sh
#   ./.github/jetls-check.sh --progress=none
#   ./.github/jetls-check.sh --print-files   # CI file list
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

# test/ uses the package env ([extras] Test), so one --root=. covers both.
files=(
    src/GameTCPopulationRD.jl
    test/runtests.jl
    demo.jl
)

print_files=false
jetls_args=()
for arg in "$@"; do
    if [[ "$arg" == "--print-files" ]]; then
        print_files=true
    else
        jetls_args+=("$arg")
    fi
done

if [[ "$print_files" == true ]]; then
    printf '%s\n' "${files[*]}"
    exit 0
fi

# Pkg Apps shims pin a Julia binary. juliaup upgrades leave that path missing.
if [[ -z "${JULIA_APPS_JULIA_CMD:-}" ]]; then
    JULIA_APPS_JULIA_CMD="$(command -v julia)"
    export JULIA_APPS_JULIA_CMD
fi

# Match aviatesk/JETLS.jl check@release: no `--threads=auto`.
jetls check --root=. --exit-severity=hint --show-severity=hint "${jetls_args[@]}" "${files[@]}"
