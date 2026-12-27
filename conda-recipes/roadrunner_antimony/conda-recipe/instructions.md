# Building `cc3d-network-solvers`

These instructions build the `cc3d-network-solvers` Conda package from this recipe for one Python version at a time.

The package contains the Python packages `roadrunner` and `antimony`. The recipe does not download or install them during the build. Instead, the platform build script copies them from a separate Conda environment named `rr_<Python-version>` (for example, `rr_3.12`). Therefore, create and populate that environment before running `conda-build`.

The current recipe uses:

- package version `0.3.2`;
- NumPy `2.5`;
- Python `3.12`, `3.13`, `3.14`, and `3.15` variants.

## 1. Check the build tools

Use a current Miniforge or Miniconda installation with `conda-build` available. `mamba` is recommended for creating environments.

```bash
conda --version
conda-build --version
mamba --version
```

If `conda-build` is not available, install it into the base environment:

```bash
conda install -n base -c conda-forge conda-build -y
```

Run the following commands from:

```text
D:\src\cc3d_build_scripts\conda-recipes\roadrunner_antimony\conda-recipe
```

On macOS or Linux, use the corresponding checkout path on that machine.

## 2. Create the RoadRunner/Antimony environment

Create one environment for each Python version you intend to build. Start with Python 3.12.

### Windows PowerShell

```powershell
mamba create -n rr_3.12 -c conda-forge python=3.12 numpy=2.5 pip -y
conda run -n rr_3.12 python -m pip install libroadrunner antimony
conda run -n rr_3.12 python -m pip check
conda run -n rr_3.12 python -c "import roadrunner, antimony; print(roadrunner.__version__); print('antimony import OK')"
```

### macOS and Linux

```bash
mamba create -n rr_3.12 -c conda-forge python=3.12 numpy=2.5 pip -y
conda run -n rr_3.12 python -m pip install libroadrunner antimony
conda run -n rr_3.12 python -m pip check
conda run -n rr_3.12 python -c "import roadrunner, antimony; print(roadrunner.__version__); print('antimony import OK')"
```

The `pip install` step is intentional. `libroadrunner` and `antimony` are currently consumed as Python wheels and are copied into the final Conda package by the recipe build script.

For the other Python versions, repeat the same commands with the version changed:

```text
rr_3.13  -> python=3.13
rr_3.14  -> python=3.14
rr_3.15  -> python=3.15
```

The tested wheel versions are currently `libroadrunner 2.12.0` and `antimony 3.3.0`. If pip selects newer versions, verify the imports before building.

## 3. Build Python 3.12

Build from the recipe directory. Build one Python version at a time because the build script copies packages from the selected `rr_<version>` environment.

### Windows PowerShell

```powershell
Set-Location 'D:\src\cc3d_build_scripts\conda-recipes\roadrunner_antimony\conda-recipe'
$env:RR_ENV_PREFIX = 'D:\miniforge3\envs\rr_3.12'

conda build . --python 3.12 -c conda-forge --no-anaconda-upload
```

`RR_ENV_PREFIX` is recommended on Windows. It avoids ambiguity if Conda is installed in a non-default location.

### macOS and Linux

```bash
cd /path/to/cc3d_build_scripts/conda-recipes/roadrunner_antimony/conda-recipe
export RR_ENV_PREFIX="$(conda info --base)/envs/rr_3.12"

conda build . --python 3.12 -c conda-forge --no-anaconda-upload
```

If the environment is under a different Conda installation, set `RR_ENV_PREFIX` to its absolute path instead:

```bash
export RR_ENV_PREFIX=/path/to/miniforge3/envs/rr_3.12
```

When `RR_ENV_PREFIX` is omitted, the scripts try to find the active Conda installation and an environment named `rr_3.12` or `rr_python3.12` automatically.

## 4. Build the remaining Python versions

For an automated build of the complete hardcoded matrix, run the orchestration script from the parent `roadrunner_antimony` directory:

Windows PowerShell:

```powershell
cd D:\src\cc3d_build_scripts\conda-recipes\roadrunner_antimony
.\build_all.ps1
```

To use a specific Conda installation:

```powershell
.\build_all.ps1 -CondaRoot D:\miniforge3
```

macOS/Linux:

```bash
cd /path/to/cc3d_build_scripts/conda-recipes/roadrunner_antimony
chmod +x build_all.sh
./build_all.sh /path/to/miniforge3
```

The scripts use the hardcoded list `3.12`, `3.13`, `3.14`, and `3.15`, create and validate each `rr_<version>` environment, and build each package sequentially. Set `SKIP_ENVIRONMENT_SETUP=1` on macOS/Linux, or pass `-SkipEnvironmentSetup` on Windows, only when the matching environments have already been prepared.

Create the matching `rr_<version>` environment first, then run the matching build command.

### Windows PowerShell

```powershell
foreach ($version in @('3.13', '3.14', '3.15')) {
    mamba create -n "rr_$version" -c conda-forge "python=$version" numpy=2.5 pip -y
    conda run -n "rr_$version" python -m pip install libroadrunner antimony
    conda run -n "rr_$version" python -m pip check

    $env:RR_ENV_PREFIX = "D:\miniforge3\envs\rr_$version"
    conda build . --python $version -c conda-forge --no-anaconda-upload
}
```

Alternatively, build a single version explicitly:

```powershell
$env:RR_ENV_PREFIX = 'D:\miniforge3\envs\rr_3.13'
conda build . --python 3.13 -c conda-forge --no-anaconda-upload
```

### macOS and Linux

```bash
for version in 3.13 3.14 3.15; do
    mamba create -n "rr_${version}" -c conda-forge "python=${version}" numpy=2.5 pip -y
    conda run -n "rr_${version}" python -m pip install libroadrunner antimony
    conda run -n "rr_${version}" python -m pip check

    export RR_ENV_PREFIX="$(conda info --base)/envs/rr_${version}"
    conda build . --python "${version}" -c conda-forge --no-anaconda-upload
done
```

## 5. Find the artifacts

On Windows, packages are normally written to:

```text
D:\miniforge3\conda-bld\win-64\
```

On macOS and Linux, use:

```bash
conda build --output . --python 3.12 -c conda-forge
```

or inspect the configured Conda build output directory:

```bash
conda config --show conda-build
```

The expected filenames are similar to:

```text
cc3d-network-solvers-0.3.2-py312_0.conda
cc3d-network-solvers-0.3.2-py313_0.conda
cc3d-network-solvers-0.3.2-py314_0.conda
cc3d-network-solvers-0.3.2-py315_0.conda
```

The build automatically creates a clean test environment and checks these imports:

```python
import roadrunner
import antimony
```

The build is successful only if those tests pass.

## 6. Optional installation test

After building, install a local artifact into a fresh environment. Do not use `--no-deps`; the purpose of this test is to verify the package metadata and runtime dependencies.

Windows example:

```powershell
mamba create -n solver_test_312 -c conda-forge python=3.12 numpy=2.5 -y
conda install -n solver_test_312 --use-local cc3d-network-solvers=0.3.2 -y
conda run -n solver_test_312 python -c "import roadrunner, antimony; print('cc3d-network-solvers OK')"
```

macOS/Linux example:

```bash
mamba create -n solver_test_312 -c conda-forge python=3.12 numpy=2.5 -y
conda install -n solver_test_312 --use-local cc3d-network-solvers=0.3.2 -y
conda run -n solver_test_312 python -c "import roadrunner, antimony; print('cc3d-network-solvers OK')"
```

Change `3.12` to the Python version being tested.

## Troubleshooting

### `Missing .../antimony` or `Missing .../roadrunner`

The matching `rr_<version>` environment either does not exist, does not contain the pip-installed packages, or uses a different site-packages layout. Verify it directly:

```bash
conda run -n rr_3.12 python -c "import sys, roadrunner, antimony; print(sys.executable)"
```

Set `RR_ENV_PREFIX` explicitly to the environment that contains those imports.

### Python version mismatch

The Conda build variant and the RoadRunner source environment must match. For example:

```text
--python 3.13  ->  RR_ENV_PREFIX points to rr_3.13
--python 3.14  ->  RR_ENV_PREFIX points to rr_3.14
```

Do not copy a Python 3.12 RoadRunner wheel into a Python 3.13 package build.

### The NumPy warning mentions version 1.26

Some conda-build versions report their internal legacy `NPY_VER` fallback even though this recipe requests `numpy=2.5`. Confirm the rendered package plan selects NumPy 2.5.5 for the target Python version. The actual host and test environments should contain NumPy 2.5.

### Uploading

The commands above use `--no-anaconda-upload`. Upload packages only after the local build and clean-environment installation tests pass.
