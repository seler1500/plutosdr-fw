# Building pluto v0.39 firmware for the PlutoSDR Nano

This branch is ADI `plutosdr-fw` **v0.39** (`9e90bce`) plus the Nano build wrapper and
fixup scripts. It produces the ramdisk/kernel/DTBs already validated on the Nano and
the final RDAS FIT (`rdas_pluto.*`).

## Branch contents

- `build_nano.sh` — wrapper around `make` with `SKIP_LEGAL=1`,
  `VIVADO_SETTINGS=/nonexistent`, the buildroot host tools in `PATH`, `CPATH` pointing at
  the buildroot external toolchain headers, and `CMAKE_POLICY_VERSION_MINIMUM=3.5`.
  Takes `XSA_FILE` (default: looks for the clean `pluto_nano` XSA in a sibling
  `../pluto-nano-hdl` or `../hdl` checkout) and make targets
  (default `build/pluto.frm build/pluto.dfu`).
- `scripts/nano_prepare_build.sh` — prefetch `u-boot-2021.07.tar.bz2` (pinned sha256
  `312b7eea…`) into `buildroot/dl/uboot-tools/` and create the placeholder
  `buildroot/board/pluto/msd/LICENSE.html` that `SKIP_LEGAL=1` omits.
- `scripts/nano_fix_host_m4.sh` — GCC ≥ 15 rejects m4's `[[__nodiscard__]]`; patches
  the generated `buildroot/output/build/host-m4-*/lib/config.h`.
- `scripts/nano_patch_dtbs.sh` — disables the three DTB nodes absent from the RDAS PL
  (`i2c@41600000`, `dma@7c420000`, `cf-ad9361-dds-core-lpc@79024000`).

Submodule pins at v0.39 (from the v0.39 tag, unchanged):

```
buildroot   e783aadc
linux       f3da30df
u-boot-xlnx 90401ce9
hdl         065c8f186
```

The handoff clone does not initialise submodules; `hdl` is not needed when you pass
`XSA_FILE` (the XSA comes from the `pluto_nano_rdas` HDL project). `u-boot-xlnx` is
needed only for `mkimage`; `buildroot` and `linux` for kernel/rootfs.

## Host prerequisites

- Linux x86_64, `git`, `build-essential`, `flex`, `bison`, `bc`, `libssl-dev`,
  `dfu-util`, `device-tree-compiler` (`fdtput`/`fdtget`), `curl`, `python3`.
- Xilinx tools are **not** required for the FIT path when a prebuilt `XSA_FILE` is
  supplied (`build_nano.sh` sets `VIVADO_SETTINGS=/nonexistent`). Vivado 2024.1 ML is
  only needed to rebuild the XSA/bit from HDL; if you run it on this style of host it
  needs the `libtinfo.so.5` → `libtinfo.so.6` symlink workaround.

## Build sequence

```sh
git clone --branch v0.39 --single-branch https://github.com/analogdevicesinc/plutosdr-fw.git
cd plutosdr-fw
git checkout -b nano-v0.39        # or cherry-pick the handoff commit containing build_nano.sh
git submodule update --init buildroot linux u-boot-xlnx

scripts/nano_prepare_build.sh

# First run fails while configuring host-m4 with GCC >= 15:
bash build_nano.sh ; scripts/nano_fix_host_m4.sh ; bash build_nano.sh

# RDAS image: supply the pluto_nano_rdas XSA from the HDL handoff repo
XSA_FILE=$PWD/../hdl/projects/pluto_nano_rdas/pluto_nano_rdas.sdk/system_top.xsa \
    bash build_nano.sh

# Patch the DTBs for the RDAS PL (no AXI IIC / TX DMA / DDS), then repack the FIT:
scripts/nano_patch_dtbs.sh
bash build_nano.sh build/pluto.itb build/pluto.frm build/pluto.dfu
```

Clean image (stock IQ path, AXI IIC kept) uses the default XSA
(`../hdl/projects/pluto_nano/pluto_nano.sdk/system_top.xsa`); only the i2c DTB patch is
needed if `axi_iic_main` was removed there too — check the node list against the PL.

## Fit / DFU expectations and checks

- `scripts/pluto.its` hashes only `fpga@1`, `linux_kernel@1`, `ramdisk@1`; hashes on
  `fdt@*` break u-boot (`hash error on fdt@2`). `fpga@1` is the **full `.bit` with
  header**, `compatible = "u-boot,zynq-fpga-enc"`.
- Expected artifacts for the final RDAS 2-ch build:
  - `system_top.bit` md5 `9a75937bc0814d5ac15681fe37d1e49b`
  - `pluto.itb` md5 `f56f81be48d3773226f375c3a403f3a7`
  - `pluto.frm` md5 `ef86724c0eb4d1fcdf799d3345a69e7f`
  - `pluto.dfu` md5 `846087d49284390170375796e0812d05`
  - kernel md5 `673cc44fbfb271ea00b2a39299809cec`, rootfs `66af7e8011cff32ac620d29c2426ba29`
- Test on hardware: RAM boot via u-boot `run ramboot_verbose` + DFU alt 1
  (`0456:b674`) before ever touching QSPI. Never flash `boot.frm`/`boot.dfu` on the
  Nano (dead RST/DFU buttons, JTAG-only recovery). QSPI stock firmware/restore
  backups are in `~/nano-backups/mtd0..3.bin`; only mtd3 is ever replaced, and
  `fit_size` must be `0x1E00000`.
- Expected boot log: `fpga_manager ... operating`, `ad9361 Rev 0 successfully
  initialized`, `cf_axi_adc ... probed ADC AD9364`; no `xiic_i2c_probe` abort (the
  fdt patch above prevents it).
- Capture/validation tools and findings: `~/fpga-demod/docs/PLUTO_NANO_RDAS.md`,
  `zynq/nano/` in that repo; target stream is 1.920 M words/s (7.68 MB/s), 512-slot
  frames, START(1)+256 payload words, ASM `0x1ACFFC1D`.
