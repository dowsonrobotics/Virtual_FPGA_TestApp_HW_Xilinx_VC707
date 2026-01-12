# Virtual FPGA TestApp Hardware - Xilinx VC707

## Overview

This document describes how to download, build and run the Virtual FPGA infrastructure for the Xilinx VC707 Virtex-7 FPGA evaluation board.

The hardware test application will write to a DDR3 memory location and read the data.

## Setup development environment

### Clone this repository

```bash
export GIT_USER=dowsonrobotics
export GIT_REPO=Virtual_FPGA_TestApp_HW_Xilinx_VC707
export GIT_BRANCH="main"

git clone -b $GIT_BRANCH https://github.com/$GIT_USER/$GIT_REPO
```

---
### Create a conda virtual environment

The `./bin/setup.sh` script provides wrapper functions for setting up a conda virtual environment with the following software packages:

```
gcc-13
python-3.13
```

Source the `./bin/setup.sh` scrpt

```bash
source ./bin/setup.sh
```

The `./bin/setup.sh` script exports several environment variables and useful shell functions.

```bash
# check conda environment name
echo $CONDA_ENV
vfpga313
```

Create top-level workspace directory:
```bash
create_project_dirs
```

Create conda environment:
```bash
create_conda_env
```

List conda environments:
```bash
conda env list
```

Activate conda environment:
```bash
export CONDA_BUILD=1
conda activate $CONDA_ENV
```

To deactivate a conda environment:
```bash
conda deactivate
```

---
### Clone third-party vendor repositories

```bash
source ./bin/setup.sh
conda activate $CONDA_ENV

# download vendor libraries
cd vendor
make all
```

---
