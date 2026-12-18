#!/bin/sh
# Prepare a clean plutosdr-fw v0.39 tree for the PlutoSDR Nano build.
# Run after `git submodule update --init buildroot linux u-boot-xlnx` (hdl not needed
# because an XSA_FILE is supplied) and BEFORE the first `bash build_nano.sh`.
set -e
cd "$(dirname "$0")/.."

# 1. buildroot's FTP fetch of u-boot-2021.07 times out; prefetch it over HTTPS with a
#    pinned checksum (buildroot/dl is not versioned).
UBOOT=buildroot/dl/uboot-tools/u-boot-2021.07.tar.bz2
if [ ! -f "$UBOOT" ]; then
    mkdir -p "$(dirname "$UBOOT")"
    echo "fetching u-boot-2021.07.tar.bz2 ..."
    curl -fsSL -o "$UBOOT" https://ftp.denx.de/pub/u-boot/u-boot-2021.07.tar.bz2 || {
        echo "HTTPS fetch failed; download it manually into $UBOOT and retry" >&2; exit 1; }
    echo "312b7eeae44581d1362c3a3f02c28d806647756c82ba8c72241c7cdbe68ba77e  $UBOOT" | sha256sum -c -
fi

# 2. build_nano.sh uses SKIP_LEGAL=1, which skips generation of
#    buildroot/board/pluto/msd/LICENSE.html, but the Makefile later expects it.
LIC=buildroot/board/pluto/msd/LICENSE.html
if [ ! -f "$LIC" ]; then
    mkdir -p "$(dirname "$LIC")"
    cat > "$LIC" <<'EOF'
<!DOCTYPE html>
<html><head><title>PlutoSDR Legal Information</title></head>
<body><h1>PlutoSDR Firmware</h1><p>Built with SKIP_LEGAL=1; see ADI plutosdr-fw legal-info for licenses.</p></body></html>
EOF
fi

echo "nano build tree prepared (remember: host-m4 config.h patch after its first configure)"
