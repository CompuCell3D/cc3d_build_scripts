#!/usr/bin/env bash
set -euo pipefail

# conda-build provides PY_VER (for example, 3.12). The fallback is useful
# when this script is inspected or run manually while preparing the RR env.
py_version="${PY_VER:-${CONDA_PYTHON_VERSION:-3.12}}"

if [[ -z "${SP_DIR:-}" ]]; then
    echo "ERROR: SP_DIR is not defined by conda-build." >&2
    exit 1
fi

case "$(uname -s)" in
    Linux*)  platform="linux" ;;
    Darwin*) platform="macos" ;;
    *)
        echo "ERROR: build.sh supports Linux and macOS only (detected $(uname -s))." >&2
        exit 1
        ;;
esac

# Prefer an explicit path. Otherwise locate the active Conda installation
# through CONDA_EXE, conda, or mamba and find the conventional RR environment.
if [[ -n "${RR_ENV_PREFIX:-}" ]]; then
    rr_prefix="${RR_ENV_PREFIX}"
else
    conda_root=""
    if [[ -n "${CONDA_EXE:-}" ]]; then
        conda_root="$(cd "$(dirname "${CONDA_EXE}")/.." && pwd)"
    elif command -v conda >/dev/null 2>&1; then
        conda_root="$(conda info --base)"
    elif command -v mamba >/dev/null 2>&1; then
        conda_root="$(mamba info --base)"
    fi

    if [[ -z "${conda_root}" ]]; then
        echo "ERROR: Cannot locate Conda. Set RR_ENV_PREFIX to the RR environment path." >&2
        exit 1
    fi

    if [[ -d "${conda_root}/envs/rr_${py_version}/lib/python${py_version}/site-packages" ]]; then
        rr_prefix="${conda_root}/envs/rr_${py_version}"
    elif [[ -d "${conda_root}/envs/rr_python${py_version}/lib/python${py_version}/site-packages" ]]; then
        rr_prefix="${conda_root}/envs/rr_python${py_version}"
    else
        echo "ERROR: Could not find rr_${py_version} or rr_python${py_version} under ${conda_root}/envs." >&2
        echo "       Set RR_ENV_PREFIX to the environment containing libroadrunner and antimony." >&2
        exit 1
    fi
fi

source_site_packages="${rr_prefix}/lib/python${py_version}/site-packages"
for package in antimony roadrunner; do
    if [[ ! -d "${source_site_packages}/${package}" ]]; then
        echo "ERROR: Missing ${source_site_packages}/${package}" >&2
        exit 1
    fi
    cp -a "${source_site_packages}/${package}" "${SP_DIR}/"
done

echo "Copied RoadRunner and Antimony from ${source_site_packages} (${platform})"
