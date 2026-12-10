# cupid firmware platform (HakiOS)

UEFI firmware for the **Xiaomi 12** (`cupid`, Qualcomm **SM8450**), from
Mu-Silicium (the `obaosp/uefi-cupid` fork — see `uefi/cupid/README.md` in the
kernel repository for provenance and the build). It carries the HakiOS XNU
loader handoff: the boot shim copies the "XNUP" payload appended after the FD
to `0xB0000000`, and the boot manager starts the payload's `loader.efi` from
there (`XnuLoaderMain`) instead of showing a menu.

| Item | Value |
| --- | --- |
| SoC package | `Silicon/Qualcomm/WaipioPkg` (SM8450, 8 cores, GIC 0x17100000) |
| Vendor hardware | **off** (`CUPID_VENDOR_HW = 0`), no `Binaries/cupid` needed |
| Display | `SimpleFbDxe` on ABL's scan-out, 1080x2400 |
| FD window | `0xA7000000` + `0x2A2000` (measured on cupid's stock `uefi.img` ELF) |
| Boot image header | v4, 4096-byte pages (`Resources/Configs/cupid.toml`) |
| Payload RAM | `0xB0000000`, 64 MiB, inside the reserved "Kernel" region |

## Memory map provenance — read this before flashing

`Library/MemoryMapLib/MemoryMapLib.c` and
`Library/ConfigurationMapLib/ConfigurationMapLib.c` come from the **ingres**
platform (the other Xiaomi SM8450 board in the tree: same DRAM base
`0x80000000`, same FD window and SoC carveouts), with cupid corrections from
the phone's measured `/proc/iomem` (FD window, splash "Display Reserved"
`0xB8000000 + 0x2B00000`, high DRAM banks). They are **not yet replaced by
cupid's own stock `uefiplat.cfg`** — board reservations differ even between
boards of the same SoC, the way obaosp/uefi-cupid's README warns. Do that
replace (HyperOS `uefi.img` of your own phone) before trusting this map
beyond a RAM boot.

## Not yet done

- Replace the ingres-derived memory/configuration maps with cupid's stock
  `uefiplat.cfg` values.
- `device-tree.dtb` for `mkboot.py`: take it from your own phone's
  `vendor_boot` (it is never committed here; the FDF's DTB section is off, so
  the FD builds without it).
- Vendor display chain (`USE_CUSTOM_DISPLAY_DRIVER = 1`) with the L3 panel
  XML, if the SimpleFbDxe GOP proves insufficient for the loader.
- ACPICA/ACPI tables for cupid (the minimal build omits them).
