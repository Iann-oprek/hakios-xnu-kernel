# UEFI for cupid (Xiaomi 12, SM8450)

A Mu-Silicium port for the Xiaomi 12 (`cupid`), following the layout of the
redwood/mayfly device ports: this directory is everything needed to turn a
fresh clone of the base tree into the cupid firmware. The kernel side is
`arch/arm64/boot/dts/cupid/` (`Documentation/porting.md` step 2 in the kernel
repository); the built files go to `firmware/cupid/uefi/` there
(`SILICIUM_UEFI.fd`, `BootShim.bin`, and a `device-tree.dtb` from the phone's
`vendor_boot`, which is never committed).

## Provenance

- Base tree: [`obaosp/uefi-cupid`](https://github.com/obaosp/uefi-cupid) at the
  commit in `BASE` — a Project-Silicium/Mu-Silicium fork (via UniXNU's
  `uefi-sheng`) carrying `Silicon/Qualcomm/WaipioPkg` (SM8450). Their
  `cupidPkg` is the starting point of `files/Platforms/Xiaomi/cupidPkg`,
  adapted for HakiOS and credited file by file below. Their port boots on a
  real cupid (BootShim + menu, header v4); its FD window
  `0xA7000000 + 0x2A2000` is measured from cupid's stock `uefi.img` ELF
  (PT_LOAD `0xA7000000`, memsz `0x2A0000`, partition `0x2A2000`).
- `mu-silicium.patch`: the two changes every HakiOS Mu-Silicium port carries —
  the boot shim copies the "XNUP" payload appended after the FD to
  `PAYLOAD_BASE` (and stops the Gunyah watchdog ABL leaves running), and the
  boot manager starts the XNU loader from that payload instead of a menu
  (`XnuLoaderMain`). Plus the mayfly-proven removal of the framebuffer-wide
  cache flush in `FrameBufferSerialPortLib`, and a `#ifndef MDEPKG_NDEBUG`
  guard around Sec's `BaseDebugLibSerialPortConstructor` call (the symbol
  does not exist in RELEASE, where DebugLib is the Null instance — found by
  this port's first CI build). Written against `BASE` (the
  redwood/mayfly equivalents are the same hunks without the debug scaffolding
  they carry).
- `XnuLoader.[ch]`: the handoff driver (stage-0 diagnostics to the `logdump`
  partition, then `LoadImage`/`StartImage` on the payload's `loader.efi`).
  `XnuLoader.c` is the redwood/poco-x5-pro version with the codename changed;
  `XnuLoader.h` is the mayfly version, where `XNU_PAYLOAD_BASE` is overridable.
- `PAYLOAD_BASE = 0xB0000000` (shim, this DSC's `-DXNU_PAYLOAD_BASE`, and the
  XNU loader's `-DPAYLOAD_BASE` must agree): the loader default `0xF0000000`
  is inside SM8450's TZApps reservation (`0xEA000000–0xF1400000` in cupid's
  memory map); `0xB0000000` is inside the reserved "Kernel" region, where
  mayfly puts its payload too. The loader keeps the kernel's memory clear of
  the payload range.

## What is here

- `BASE`: the base-tree commit the port is made on;
- `mu-silicium.patch`: changes to existing files (above);
- `files/`: new files: `Platforms/Xiaomi/cupidPkg` (memory map, driver list —
  blob-free: no `Binaries/cupid` needed), `BootManagerLib/XnuLoader.[ch]`
  (handoff), `Resources/Configs/cupid.toml` (FD window `0xA7000000/0x2A2000`,
  boot-image header v4 — v0 does not hand off on cupid's ABL);
- `apply.sh` / `export.sh`: rebuild the tree from `BASE` + this directory, and
  the reverse.

## Build

Packages as in the base tree's `setup_env.sh` (Ubuntu: `git` + the
aarch64 clang/lld/nasm toolchain; Arch: `base-devel lld nasm clang llvm
aarch64-linux-gnu-gcc python python-pip python-virtualenv`). GitHub Actions
runs the same steps in `.github/workflows/build-cupid-uefi.yml`:

```sh
uefi/cupid/apply.sh                  # clones the base tree (~3 GB with submodules) beside this repo
python3 -m venv venv && venv/bin/pip install -r Mu-cupid/pip-requirements.txt
cd Mu-cupid
source ../venv/bin/activate
python3 build_uefi.py -d cupid -r RELEASE   # -> Build/cupidPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd
```

The `mu_nasm` dependency comes through NuGet and wants Mono; without Mono,
point it at the system nasm:

```sh
D=Mu_Basecore/BaseTools/Bin/mu_nasm_extdep
mkdir -p $D/Linux-x86-64
echo 'version: 20016.1.1' > $D/extdep_state.yaml
ln -s /usr/bin/nasm /usr/bin/ndisasm $D/Linux-x86-64/
```

`build_uefi.py` also compiles `BootShim/BootShim.bin` (with cupid's FD
base/size from `cupid.toml`) and packs the Android boot image when a
`Resources/DTBs/cupid.dtb` is present; ours builds the FD without one (the
FDF's DTB section is off). Copy `SILICIUM_UEFI.fd` and `BootShim.bin` into
`firmware/cupid/uefi/` of the kernel checkout, add a `device-tree.dtb` from
your phone's `vendor_boot`, and `board.dts`'s `uefi { }` section
(`fd-base = <0xA7000000>`, `fd-size = <0x2A2000>`, `header-version = <4>`)
makes `arch/arm64/boot/mkboot.py` pack `boot.img` for `fastboot boot`.
Nothing is written to the phone's storage by any of this; a reboot brings
Android back.

## Not yet on a phone

This firmware has been **built** (CI) but not booted: the memory/configuration
maps are still the ingres-derived ones (see `cupidPkg/README.md`), and the
first `fastboot boot` on a cupid — loader log says `platform cupid` — is the
test that counts (kernel `Documentation/porting.md` steps 2–3).
