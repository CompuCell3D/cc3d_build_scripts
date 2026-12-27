#!/usr/bin/env bash
set -euo pipefail

# Keep the release matrix in one obvious place.
python_versions=(3.12 3.13 3.14 3.15)

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
recipe_dir="${script_dir}/conda-recipe"

if [[ $# -gt 1 ]]; then
    echo "Usage: $0 [conda-root]" >&2
    exit 2
fi

conda_root="${1:-${CONDA_ROOT:-}}"
if [[ -z "${conda_root}" && -n "${CONDA_EXE:-}" ]]; then
    conda_root="$(cd "$(dirname "${CONDA_EXE}")/.." && pwd)"
fi
if [[ -z "${conda_root}" ]] && command -v conda >/dev/null 2>&1; then
    conda_root="$(conda info --base)"
fi
if [[ -z "${conda_root}" ]]; then
    echo 'Could not locate Conda. Pass the Conda root as the first argument or set CONDA_ROOT.' >&2
    exit 1
fi

conda_root="$(cd "${conda_root}" && pwd)"
conda_exe="${conda_root}/bin/conda"
conda_build="${conda_root}/bin/conda-build"

if [[ ! -x "${conda_exe}" ]]; then
    conda_exe="$(command -v conda || true)"
fi
if [[ -z "${conda_exe}" || ! -x "${conda_exe}" ]]; then
    echo "Conda executable not found under ${conda_root}." >&2
    exit 1
fi
if [[ ! -x "${conda_build}" ]]; then
    conda_build="$(command -v conda-build || true)"
fi
if [[ -z "${conda_build}" || ! -x "${conda_build}" ]]; then
    echo 'conda-build was not found. Install it in the selected Conda installation.' >&2
    exit 1
fi
if [[ ! -d "${recipe_dir}" ]]; then
    echo "Recipe directory not found: ${recipe_dir}" >&2
    exit 1
fi

echo "Conda root: ${conda_root}"
echo "Recipe:    ${recipe_dir}"
echo "Python:    ${python_versions[*]}"

for version in "${python_versions[@]}"; do
    environment_name="rr_${version}"
    environment_prefix="${conda_root}/envs/${environment_name}"

    echo "=== Python ${version} ==="

    if [[ "${SKIP_ENVIRONMENT_SETUP:-0}" != '1' ]]; then
        if [[ ! -d "${environment_prefix}" ]]; then
            "${conda_exe}" create -n "${environment_name}" -c conda-forge "python=${version}" numpy=2.5 pip -y
        else
            echo "Reusing existing environment: ${environment_prefix}"
        fi
        "${conda_exe}" run -n "${environment_name}" python -m pip install libroadrunner antimony
        "${conda_exe}" run -n "${environment_name}" python -m pip check
        "${conda_exe}" run -n "${environment_name}" python -c 'import roadrunner, antimony; print("RoadRunner and Antimony imports OK")'
    fi

    if [[ ! -d "${environment_prefix}" ]]; then
        echo "RoadRunner environment not found: ${environment_prefix}" >&2
        exit 1
    fi

    export RR_ENV_PREFIX="${environment_prefix}"
    "${conda_build}" "${recipe_dir}" --python "${version}" -c conda-forge --no-anaconda-upload
done

unset RR_ENV_PREFIX
echo 'All cc3d-network-solvers builds completed successfully.'
