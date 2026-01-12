#!/bin/bash

# Copyright (c) 2026 Elvis Dowson. All Rights Reserved.

# Filename    : setup.sh
# Description : Script to setup, configure, clone and build projects in the current workspace.

# common variables
red=$(tput setaf 1)
green=$(tput setaf 2)
yellow=$(tput setaf 3)
blue=$(tput setaf 4)
reset=$(tput sgr0)

CURRENT_DIR=`pwd`
SCRIPT_DIR=$(cd "$(dirname "$BASH_SOURCE")" ; pwd)
TOP_DIR=$(cd "$SCRIPT_DIR/.." ; pwd)

# config variables
CONFIG=${1:-"py313"}
OPTION=${2:-"gcc"}

###################################################
# Setup environment variables
# Globals:
#   None.
# Arguments:
#   MOUNT point
#   FOLDER location
#   PROJECT name
#   PYTHON_VERSION
#   CONDA_ENV_NAME
#   CONDA_CHANNEL
# Returns:
#   None.
###################################################
function setup_env_var()
{
  export MOUNT_HOME=${1:-"/home/$USER/mount"}
  export FOLDER=${2:-"project/hardware/tutorial/bsv"}
  export FOLDER_ROOT="$MOUNT_HOME/$FOLDER"
  export PROJECT=${3:-"vfpga"}
  export WORKSPACE="$FOLDER_ROOT/$PROJECT"

  export CONDA_ENV_NAME=${4:-"$PROJECT"}
  export GCC_VERSION=${5:-"13"}
  export PYTHON_VERSION=${6:-"3.13"}
  export CONDA_ENV="$CONDA_ENV_NAME${PYTHON_VERSION//[-.]/}"
  export CONDA_CHANNEL=${7:-"conda-forge"}

}

###################################################
# Create project directories
# Globals:
#   None.
# Arguments:
#   MOUNT point location
#   WORKSPACE location
#   PROJECT name
# Returns:
#   None.
###################################################
function create_project_dirs()
{
  setup_env_var \
    ${1:-"/home/$USER/mount"} \
    ${2:-"project/hardware/tutorial/bsv"} \
    ${3:-"vfpga"}

  mkdir -p \
  $WORKSPACE \
}

###################################################
# Create conda environment
# Globals:
#   None.
# Arguments:
#   PYTHON_VERSION
#   CONDA_ENV_NAME
#   CONDA_CHANNEL
# Returns:
#   None.
###################################################
function create_conda_env()
{
  local CONDA_ENV_NAME=${1:-"vfpga"}
  local GCC_VERSION=${2:-"13"}
  local PYTHON_VERSION=${3:-"3.13"}
  local CONDA_ENV="$CONDA_ENV_NAME${PYTHON_VERSION//[-.]/}"
  local CONDA_CHANNEL=${4:-"conda-forge"}

  # check if conda environment exists
  if conda env list | grep -q "\b$CONDA_ENV\b"; then
    echo "$CONDA_ENV conda environment already exists."
  else
    # create conda environment
    conda create -y \
      python=$PYTHON_VERSION \
      -n $CONDA_ENV \
      -c $CONDA_CHANNEL

    # install packages into conda environment
    conda install -y \
      -n $CONDA_ENV \
      -c $CONDA_CHANNEL \
      cmake \
      cxx-compiler \
      gcc_linux-64=$GCC_VERSION \
      gxx_linux-64=$GCC_VERSION

    export CONDA_BUILD=1
    conda activate $CONDA_ENV

    echo "c compiler  : ${yellow}${CC}${reset}"
    echo "c++ compiler: ${yellow}${CPP}${reset}"

    pip install \
      --upgrade pip

    pip install \
      --upgrade \
      hjson=3.1.0 \
      pyserial==3.5

    # install packages from source into conda environment
    #_install_googletest_pkgs
  fi
}

###################################################
# Update conda environment
# Globals:
#   None.
# Arguments:
#   CONDA_ENV_NAME
#   CONDA_CHANNEL
#   PACKAGES
# Returns:
#   None.
###################################################
function update_conda_env()
{
  conda update \
    -n ${1:-"base"} \
    -c ${2:-"defaults"} \
       ${3:-"conda"}
}

###################################################
# Remove conda environment
# Globals:
#   None.
# Arguments:
#   CONDA_ENV_NAME
# Returns:
#   None.
###################################################
function remove_conda_env()
{
  setup_env_var

  conda env remove -y \
    -n ${1:-"$CONDA_ENV"}
}

##### script functions #####

###################################################
# Clone git repo, update using git pull rebase if it already exists
# Globals:
#   None.
# Arguments:
#   GIT_REPO url
#   GIT_BRANCH branch
#   LOCAL_DIR directory
# Returns:
#   None.
###################################################
function git_clone {
  # check if git repo url has been specified, if not exit.
  if [ -z "$1" ]; then
    echo "${red}git_clone error: url not specified, please specify a valid url${reset} "
    exit 1
  else
    GIT_REPO=$1
    GIT_REPO_NAME=$(basename "$1" .git)
  fi

  # check if repo branch has been specified, default to master branch if not specifed.
  if [ -z "$2" ]; then
    BRANCH="master"
  else
    BRANCH=$2
  fi

  # check if local directory has been specified, default to none.
  if [ -z "$3" ]; then
    LOCAL_DIR=""
  else
    LOCAL_DIR=$3
  fi

  # update repo if it exists, else clone repo
  if [ -d "$LOCAL_DIR" ]; then
    cd "$LOCAL_DIR"

    # check if repo has submodules
    if [ -f ".gitmodules" ]; then
      echo "updating repo and submodules: ${blue}$LOCAL_DIR:$BRANCH${reset}"
      git pull --rebase --recurse-submodules
      git submodule update --init --recursive
    else
      echo "updating repo: ${blue}$LOCAL_DIR:$BRANCH${reset}"
      git pull --rebase
    fi

    cd ../
  else
    git clone -b $BRANCH --recurse-submodules $GIT_REPO $LOCAL_DIR
  fi
}

###################################################
# Add git repo as a submodule, update using git pull rebase if it already exists
# Globals:
#   None.
# Arguments:
#   GIT_REPO url
#   GIT_BRANCH branch
#   LOCAL_DIR directory
# Returns:
#   None.
###################################################
function git_submodule_add {
  # check if git repo url has been specified, if not exit.
  if [ -z "$1" ]; then
    echo "${red}git_clone error: url not specified, please specify a valid url${reset} "
    exit 1
  else
    GIT_REPO=$1
    GIT_REPO_NAME=$(basename "$1" .git)
  fi

  # check if repo branch has been specified, default to master branch if not specifed.
  if [ -z "$2" ]; then
    BRANCH="master"
  else
    BRANCH=$2
  fi

  # check if local directory has been specified, default to none.
  if [ -z "$3" ]; then
    LOCAL_DIR=""
  else
    LOCAL_DIR=$3
  fi

  # check if repo has submodules
  if [ -f ".gitmodules" ] && [ -d "$LOCAL_DIR" ]; then
    echo "update repo and submodules: ${blue}$LOCAL_DIR:$BRANCH${reset}"
    git submodule update --init --recursive
  else
    echo "add repo as submodule: ${blue}$LOCAL_DIR:$BRANCH${reset}"
    git submodule add -b $BRANCH $GIT_REPO $LOCAL_DIR
  fi
}

###################################################
# Function to git sparse clone git repo directories
# Globals:
#   None.
# Arguments:
#   GIT_REPO url
#   LOCAL_DIR directory
#   GIT_BRANCH branch
# Returns:
#   None.
###################################################
function git_sparse_clone {
  URL="$1" LOCAL_DIR="$2"

  # check if repo branch has been specified, default to master branch if not specifed
  if [ -z "$3" ]; then
    echo "setting branch to master"
    BRANCH="master"
    # shift positional oarameters, such as arguments passed, to the left,
    # putting each parameter in a lower position
    shift 2
  else
    echo "setting branch to $3"
    BRANCH=$3
    shift 3
  fi

  mkdir -p "$LOCAL_DIR"
  cd "$LOCAL_DIR"

  git init
  git remote add -f origin "$URL"

  git config core.sparseCheckout true

  # Loops over remaining args
  for i; do
    echo "$i" >> .git/info/sparse-checkout
  done

  git checkout $BRANCH
  cd $WORKSPACE_SRC
}

###################################################
# Internal function to download github repository
# as tarball.
# Globals:
#   None.
# Arguments:
#   GIT_USER
#   GIT_REPO
#   VERSION of library.
#   DOWNLOAD_PATH to download the library
# Returns:
#   EXAMPLE_VERSION
#   EXAMPLE_ROOT_PATH
###################################################
function _download_github_repository {
  local GIT_USER=${1:-"dowsonrobotics"}
  local GIT_REPO=${2:-"Virtual_FPGA_TestApp_HW_Xilinx_VC707"}
  local VERSION=${3:-"main"}
  local DOWNLOAD_PATH=${4:-"$TOP_DIR/repo/$GIT_USER"}

  echo "downloading $GIT_USER/$GIT_REPO-$VERSION to $DOWNLOAD_PATH"
  set -x

  if [[ ! -d $DOWNLOAD_PATH ]]; then
    mkdir -p $DOWNLOAD_PATH
  fi
  pushd $DOWNLOAD_PATH/.. > /dev/null

  # download
  local GIT_TAG=$VERSION
  local GIT_BRANCH=$VERSION
  local FILE="$GIT_REPO-$VERSION.tar.gz"

  # remove previous download
  if [[ -f $FILE ]]; then
    rm $FILE
  fi

  # download tarball archive
  if [[ ! -f $FILE ]]; then
    echo "downloading $GIT_REPO-$VERSION to $DOWNLOAD_PATH"
    wget -q --show-progress --progress=bar:force:noscroll \
      https://github.com/$GIT_USER/$GIT_REPO/tarball/$GIT_TAG \
      -O $FILE
  fi

  # extract
  if [[ -d $DOWNLOAD_PATH/$GIT_REPO ]]; then
    rm -Rf $DOWNLOAD_PATH/$GIT_REPO
  fi
  tar -xzvf $FILE # --strip-components=1 $DOWNLOAD_PATH/$GIT_REPO
  rm $FILE
  mv $GIT_USER-* $DOWNLOAD_PATH/$GIT_REPO

  # done
  popd > /dev/null
  set +x
}

##### workspace management #####

# function to create workspace
function _create_workspace {
  # check if workspace exists
  WORKSPACE_EXISTS=0
  if [ -d $WORKSPACE ] ; then WORKSPACE_EXISTS=1 ; fi

  # create workspace if it does not exist
  if [ $WORKSPACE_EXISTS -eq 0 ] ; then
    mkdir -p $WORKSPACE

  # else reuse workspace if it already exists
  elif [ $WORKSPACE_EXISTS -gt 0 ] ; then
    echo "using workspace: ${yellow}${WORKSPACE}${reset}"
  fi
}

# function to configure workspace
function _configure_workspace {
  # check if workspace configuration directory (.catkin_tools) exists
  WORKSPACE_CONFIG_EXISTS=0
  if [ -d .catkin_tools ] ; then WORKSPACE_CONFIG_EXISTS=1 ; fi

  # create workspace configuration if it does not exist
  if [ $WORKSPACE_CONFIG_EXISTS -eq 0 ] ; then

    # configure workspace with install space
    catkin config --install

  # else reuse workspace configuration if it already exists
  elif [ $WORKSPACE_CONFIG_EXISTS -gt 0 ] ; then
    echo "workspace: ${green}${WORKSPACE}${reset} has already been configured"
    #catkin config
  fi
}

# function to reset workspace
function reset_workspace {
  rm -rf $WORKSPACE_SRC
  make clean
  cd $CURRENT_DIR
}

# function to clean workspace
function clean_workspace {
  make clean
}

# function to compile workspace
function compile_workspace {
  cd $WORKSPACE
  make
  cd $CURRENT_DIR
}

##### install packages #####

###################################################
# Clone googletest packages from source and install
# into the current conda environment.
# Globals:
#   None.
# Arguments:
#   None.
# Returns:
#   None.
# Notes: The git_clone function redefines the
# $GIT_REPO_NAME variable.
###################################################
function _install_googletest_pkgs {
  local TMP_DIR="/tmp"
  local GIT_USER="google"
  local GIT_REPO_NAME="googletest"
  local GIT_BRANCH=${1:-"master"}

  local SRC_DIR=$TMP_DIR/${GIT_USER}/${GIT_REPO_NAME}/src
  local BUILD_DIR=$TMP_DIR/${GIT_USER}/${GIT_REPO_NAME}/build
  local INSTALL_DIR=${CONDA_PREFIX}

  # clone
  echo "cloning: ${yellow}${GIT_USER}/${GIT_REPO_NAME}${reset}"
  pushd $TMP_DIR > /dev/null
  git_clone https://github.com/${GIT_USER}/${GIT_REPO_NAME}.git $GIT_BRANCH $SRC_DIR

  # configure
  echo "configuring: ${yellow}${GIT_USER}/${GIT_REPO_NAME}${reset}"
  mkdir -p $BUILD_DIR
  pushd $BUILD_DIR > /dev/null
  # configure for installing into an existing conda environment
  # configure, build shared libs.
  cmake \
  -DCMAKE_INSTALL_PREFIX="${CONDA_PREFIX}" \
  -DCMAKE_BUILD_TYPE="Release" \
  -DBUILD_GMOCK=ON \
  -DBUILD_SHARED_LIBS=ON \
  ../src

  # build
  echo "building: ${yellow}${GIT_USER}/${GIT_REPO_NAME}${reset}"
  make -j8

  # install
  echo "installing: ${yellow}${GIT_USER}/${GIT_REPO_NAME}${reset}"
  make -j8 install
  popd > /dev/null

  popd > /dev/null
}

##### download libraries #####

##### clone repositories #####

##### download examples #####

##### setup virtual-fpga-testapp-hw-xilinx-vc707 development environment #####

## virtual-fpga-testapp-hw-xilinx-vc707
function _setup_workspace_virtual_fpga_testapp_hw_xilinx_vc707_tutorial {
  echo "setting up workspace: ${yellow}Virtual_FPGA_TestApp_HW_Xilinx_VC707${reset}"
  _create_workspace
  #_configure_workspace

  # clone common packages

  # workspace option
  if [ -z "$OPTION" ]; then
    # default: gcc
    echo "using default ${yellow}gcc${reset} configuration"
    # libraries
    # _download_github_repository 'username' "repository" "main" "$TOP_DIR/repo/username"
    # examples
    # applications
  elif [ "$OPTION" == "other" ]; then
    echo "option: other"
    cd $WORKSPACE_SRC
    # libraries
    # repo1: git_clone <repo1> <branch>
    # applications
    # repo2: git_clone <repo2> <branch>
    cd $CURRENT_DIR
  fi

  # build
  #compile_workspace
  #compile_isolated_workspace
}

##### main script entrypoint #####

# main entrypoint function
function _main {
  # environment variables
  setup_env_var

  # display script and workspace information
  #echo "executing script" $0
  echo "workspace dir:" ${yellow}${WORKSPACE}${reset}

  # activate conda environment
  export CONDA_BUILD=1
  #conda activate $CONDA_ENV

  # setup config: vfpga
  #[ "$CONFIG" == "vfpga" ] && { _setup_workspace_virtual_fpga_testapp_hw_xilinx_vc707_tutorial $OPTION; }

  # deactivate
  #conda deactivate;

  #exit 0;

}

# make sure config and option are supplied as command line arguments
#[ $# -eq 0 ] && { echo "usage: $0 config option"; exit 1; }

# run main entrypoint
_main
