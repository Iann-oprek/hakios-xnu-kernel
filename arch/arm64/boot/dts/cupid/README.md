# Xiaomi 12 (`cupid`)

| | |
| --- | --- |
| Device | Xiaomi 12 (cupid) |
| SoC | Qualcomm Snapdragon 8 Gen 1 (SM8450, "waipio"); `soc.dtsi` |
| Maintainer | — |
| State | Package written and validated against the phone's device tree; **not yet seen on a phone**. No feature is listed yet, so the first boot (`phone_first`) touches nothing of the hardware. For a phone boot, step 2 of `Documentation/porting.md` is written (`uefi/cupid/` in this repo, CI-green) but not yet run on a phone, and step 3 (`loader { fb-base }`) still needs the phone. |

Nothing in the procedure writes to the phone's storage. It is started with `fastboot boot` and runs
from RAM; a reboot brings Android back. It needs an unlocked bootloader.

## State

"Compiles", "passes the host tests" and "seen working on the phone" are three different statements.
Everything below is the first two; nothing is the third.

| What | Feature / boot argument | State |
| --- | --- | --- |
| Boot to the home screen | — (`phone_first`) | Written, not seen on a phone. Needs the cupid UEFI (below) and a loader `fb-base` measured on the phone. |
| Touch | ST FTS SPI (`fts@0`, SE11 SPI in the vendor tree) | Not listed. The SPI touch driver (`board/fts.c`) exists; `touch { }` still has to be filled in (serial engine, clocks/vote register via `tools/qupclocks.py`, pins, RPMh supplies). |
| Buttons | `buttons-pmic` / `buttons=1` | Data written (`buttons { }`: PMK8350 PON `pon_hlos@1300`, volume-up = GPIO6 of the PM8350), feature not listed. The SM8450 arbiter is SPMI version 7 (two buses); per `Documentation/chipsets.md` it has not been seen on a phone — `buttons=1` only reads, so it is the probe for it. |
| CPU frequency | `cpufreq-epss` / `cpufreq=1` | Data written (EPSS, 3 domains, 4+3+1 cores), feature not listed. Can be listed next, after the first boot. |
| Brightness | `backlight { }` = `dcs` / `backlight=1` looks, `=2` writes | Panel `qcom,mdss_dsi_l3_42_02_0a_dsc_cmd` (1080x2400, command mode, DSC). Clock offsets filled in (see below). Not tried on a phone. |
| Temperature | `thermal { }` (not written) / `thermal=1` | TSENS addresses are in `soc.dtsi`; a board `thermal { }` section is still to write. |
| GPU | Adreno 730 | **Not supported by the A660-family driver** (`gpu-a660` is 642/642L/643/660-class). The Adreno 7xx GMU sequence is work in `board/adreno.c`, not data. Darwin draws in software with `gpu=0` meanwhile. |
| Sound, camera, Wi-Fi, haptics | | Not started. Wi-Fi is a WCN6750-class radio but needs `ipc { }` (see below) and `wifi { }`; sound needs the LPASS/WCD938x path and the ADSP. |

## Where the values come from

Started with `tools/boards.py new cupid --soc sm8450 --dts cupid.dts --panel qcom,mdss_dsi_l3_42_02_0a_dsc_cmd --description "Xiaomi 12"`,
where `cupid.dts` is the decompiled downstream device tree of the phone (the same class of tree
`Documentation/porting.md` step 1 takes from `/sys/firmware/fdt`; upstream example:
`sm8450-mainline/fdt`). The panel name is the one Android passes in `msm_drm.dsi_display0=`.

Hand corrections and fills, each with its source:

- `clocks { }` offsets (not in any device tree): `gcc_disp_ahb_clk` halt register `0x37004` from
  `gcc-waipio.c`, and `disp_cc_mdss_ahb_clk` `0x80a4` from `dispcc-waipio.c`, both in Xiaomi's SM8450
  kernel (`xiaomi-sm8450-kernel/android_kernel_platform_msm-kernel`, lineage-20). `mdss_gdsc` `.gdscr`
  `0x9000` from mainline `dispcc-sm8450.c` (the vendor file defines no GDSC struct). Note mainline's
  `gcc_qmip_disp_ahb_clk` at `0x37008` is a different branch clock.
- `cpufreq { }`: the tool also read `0x17d09804/08/0c` as domains from the decompiled tree; mainline
  `sm8450.dtsi` (`cpufreq@17d91000`, `qcom,sm8450-cpufreq-epss`) has exactly three domains of `0x1000`:
  `0x17d91000/2000/3000`, cpu0-3 / cpu4-6 / cpu7 (`qcom,freq-domain` 0/1/2).
- `platform { } small-cores`: the tool wrote `0x70`; the decompiled tree had replaced cpu0-3's
  `capacity-dmips-mhz` with a phandle. SM8450 is 4x A510 + 3x A710 + 1x X2, so the small cores are
  cpu0-3: `0x0f`.
- `buttons { }`: PMK8350 `pon_hlos@1300` (slave 0 → `0x013`) and volume-up `gpios = <… 6 1>` of the
  PM8350 (slave 1, GPIO6: `0x88 + 6 - 1 = 0x8d` → `0x18d`), as in `arch/arm64/boot/dts/_template/board.dts`.
- `spmi { }`: version 7 arbiter, bus 0 `cnfg` `0x0c42d000` (the bus with the power key's PMIC);
  bus 1 `cnfg` is `0x0c432000` (`tools/boards.py new` note).

Left out on purpose, with the tool's reason: `ipc { }` (the way to the other processors was not all
found — `smem-lock` missing; needed for `adsp` and `wifi-wcn6750`), `adreno { }` (GPU blocks not all
found, and see the GPU row above), the `lpass { }` block (commented template in `soc.dtsi`).

Validate again any time with:

```sh
tools/boards.py compare cupid --dts cupid.dts --panel qcom,mdss_dsi_l3_42_02_0a_dsc_cmd
```

Expect it to name the three hand corrections above as "different" — they are.

## What a boot needs besides this package

1. **A Mu-Silicium UEFI port for cupid** (`Documentation/porting.md` step 2) — written in
   `uefi/cupid/` of this repository (blob-free `cupidPkg` on `obaosp/uefi-cupid`, adapted to the
   HakiOS redwood/mayfly pattern; CI builds it green, FD exactly `0x2A2000` at `0xA7000000`,
   header v4 — see that directory's README). Still open: replace the ingres-derived
   memory/configuration maps with cupid's stock `uefiplat.cfg` from your own phone's firmware,
   and put the three build files (`SILICIUM_UEFI.fd`, `BootShim.bin`, `device-tree.dtb` from
   `vendor_boot`) into `firmware/cupid/uefi/`. Until the first `fastboot boot` on a phone, the
   kernel and loader build and are checked in CI/QEMU, but nothing boots on the phone.
2. The loader's `fb-base` (`loader { }`) and the I/O window (`platform { } io-base/io-size`), from the
   first loader run on the phone (porting.md step 3).
3. Apple's IPSW for Darwin's images, and the phone's own firmware files for GPU/touch/DSP later.
   None of those are in this repository.

So: nobody can boot this package alone yet. What they can do today is build it and run every check
that needs no phone (`make check`, `tools/boards.py doctor cupid`), which is what
`.github/workflows/build-cupid.yml` does on every push.

## Notes

- `features = <>;` is deliberate: a feature is listed once its driver has been seen to work on this
  board. `tools/boards.py status cupid` says what can be listed next (cpufreq-epss, ddr-rpmh, then
  buttons-pmic with `buttons=1` looks-only).
- The phone has variants (e.g. the panel node above is the one this tree boots with); a tree from a
  different unit may name a different `msm_drm.dsi_display0=` panel.
