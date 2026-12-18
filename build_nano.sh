#!/bin/bash
# Build ADI plutosdr-fw v0.39 for the PlutoSDR Nano using the clean k-iseri pluto_nano XSA.
# Usage: bash ~/adi-plutosdr-fw/build_nano.sh [make targets...]
set -e
cd "$(dirname "$0")"
SELF_DIR=$(cd "$(dirname "$0")" && pwd)
XSA=${XSA_FILE:-}
if [ -z "$XSA" ]; then
    # sibling checkout of the private HDL repo may be named pluto-nano-hdl (GitHub) or hdl (local)
    for cand in "$SELF_DIR/../pluto-nano-hdl/projects/pluto_nano/pluto_nano.sdk/system_top.xsa" \
                "$SELF_DIR/../hdl/projects/pluto_nano/pluto_nano.sdk/system_top.xsa"; do
        [ -f "$cand" ] && XSA=$cand && break
    done
    XSA=${XSA:-$SELF_DIR/../pluto-nano-hdl/projects/pluto_nano/pluto_nano.sdk/system_top.xsa}
fi
export PATH="$PWD/buildroot/output/host/bin:$PWD/buildroot/output/host/sbin:$PATH"
export CPATH="$PWD/buildroot/output/host/opt/ext-toolchain/include"
export CMAKE_POLICY_VERSION_MINIMUM=3.5
targets=("$@")
[ ${#targets[@]} -eq 0 ] && targets=(build/pluto.frm build/pluto.dfu)
exec make SKIP_LEGAL=1 VIVADO_SETTINGS=/nonexistent XSA_FILE="$XSA" "${targets[@]}"
