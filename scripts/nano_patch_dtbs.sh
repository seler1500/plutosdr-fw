#!/bin/sh
# Patch the v0.39 Pluto DTBs for the RDAS-only PL (no AXI IIC, no TX DMA, no DDS):
#   /fpga-axi/i2c@41600000                 status = "disabled"  (axi_iic_main removed)
#   /fpga-axi/dma@7c420000                 status = "disabled"  (TX DMA removed)
#   /fpga-axi/cf-ad9361-dds-core-lpc@79024000 status = "disabled"  (DDS removed)
# Run after the first build produced build/*.dtb, then rebuild the FIT:
#   bash build_nano.sh build/pluto.itb build/pluto.frm build/pluto.dfu
# For the alt-mode (IQ + RDAS) build, only disable i2c if axi_iic is still absent and
# keep the nodes your PL actually has.
set -e
cd "$(dirname "$0")/.."
for d in build/zynq-pluto-sdr.dtb build/zynq-pluto-sdr-revb.dtb build/zynq-pluto-sdr-revc.dtb; do
    [ -f "$d" ] || { echo "missing $d" >&2; exit 1; }
    fdtput -t s "$d" /fpga-axi/i2c@41600000 status disabled
    fdtput -t s "$d" /fpga-axi/dma@7c420000 status disabled
    fdtput -t s "$d" /fpga-axi/cf-ad9361-dds-core-lpc@79024000 status disabled
    echo "patched $d"
done
echo "now rebuild: bash build_nano.sh build/pluto.itb build/pluto.frm build/pluto.dfu"
