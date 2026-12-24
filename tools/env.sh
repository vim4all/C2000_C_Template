# Sourced by the run_*.sh scripts: where the TI tools are.
# The dev container sets these; on a host they default to ~/ti, where
# install_toolchain.sh puts them.
export CGT_ROOT="${CGT_ROOT:-$HOME/ti/ti-cgt-c2000_22.6.1.LTS}"
export C2000WARE_ROOT="${C2000WARE_ROOT:-$HOME/ti/C2000Ware_26_02_00_00}"
export CCS_ROOT="${CCS_ROOT:-$HOME/ti/ccs2101/ccs}"

PROJECT=C2000_C_Template
CCXML_DEFAULT=targetConfigs/TMS320F28379D.ccxml

build_dir() { echo "build/${BUILD_DIR_PREFIX:-}$1"; }

check_build_type() {
    [[ "$1" == Debug || "$1" == Release ]] && return
    echo "Error: build type must be Debug or Release, got '$1'"
    exit 1
}
