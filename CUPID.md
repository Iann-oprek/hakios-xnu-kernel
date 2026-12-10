# Xiaomi 12 (`cupid`) — port HakiOS/XNU

Pengembangan di branch `cupid` (dari `common`): paket device Xiaomi 12 **SM8450**
(Snapdragon 8 Gen 1) + build GitHub Actions. Kernel XNU-nya generik per-board —
satu kernel melayani semua board yang paketnya ada di tree saat build, board
dipilih saat boot dari `/chosen/darwin-board`. Jadi porting cupid = menambah
paket data, bukan fork kernel.

## Isi branch ini

| File | Isi |
|---|---|
| `arch/arm64/boot/dts/cupid/board.dts` | Board Xiaomi 12: panel, tombol (PMK8350 PON, PM8350 GPIO6), RTC, boot (`fastboot-product = "cupid"`) |
| `arch/arm64/boot/dts/cupid/soc.dtsi` | SoC SM8450: clock Gcc/DispCC + offset display, EPSS 3 domain (4+3+1), SPMI arbiter v7 bus 0, TSENS, UFS, GIC, TLMM |
| `arch/arm64/boot/dts/cupid/README.md` | Status jujur per-fitur, sumber tiap nilai, dan yang masih kurang |
| `uefi/cupid/` | Port UEFI Mu-Silicium `cupidPkg` (overlay `files/` + `mu-silicium.patch` + `BASE` di atas fork `obaosp/uefi-cupid`), pola redwood/mayfly |
| `.github/workflows/build-cupid.yml` | CI: validasi paket + host test + build loader (job `check`), lalu build kernel penuh jalur LLVM + payload `make image DEVICE=cupid` (job `kernel`) |
| `.github/workflows/build-cupid-uefi.yml` | CI UEFI: clone base @ `BASE` + patch + overlay, build `SILICIUM_UEFI.fd` + `BootShim.bin` (artifact) |

Catatan git: `.gitignore` upstream mengabaikan `arch/arm64/boot/dts/*/` (paket
biasanya tinggal di branch `devices` atau repo device sendiri). Di fork ini
paket cupid di-commit paksa:

```sh
git add -f arch/arm64/boot/dts/cupid
```

## Status (2026-12-11)

- `tools/boards.py check` → `3 boards, 3 SoCs: ok`; `doctor cupid` tersisa
  langkah 2–3 (`Documentation/porting.md`); `status cupid`: yang bisa
  di-list berikutnya `cpufreq-epss`, `ddr-rpmh`, `buttons-pmic`,
  `display-scan`. **`features = <>;` sengaja** — belum ada yang terverifikasi
  di HP.
- Build loader lokal: OK (tabel kernel memuat `cupid`; loader baru memasukkan
  board yang punya `loader { }`, cupid belum).
- Build kernel lokal (jalur LLVM, dari path tanpa spasi — Makefile `mig`
  bawaan Apple pecah di path berspasi): **OK**, `mach.development.bcm2837`
  18.4 MB dengan baris board cupid ter-compile di dalamnya.
- `make check` upstream di HEAD `common` saat ini merah sendiri (bukan
  karena cupid; semua terverifikasi sama persis di clone pristine):
  lint docs menunjuk `components/metal/` yang tidak ada di branch ini, dan
  host-test `tools_test` (2), `maintainers_test` (2), `darwin_tools_test`
  (1), `bootargs_test` (1) gagal, plus host-compile `adreno.c`/`ufs.c`.
  Workflow menjalankan `make check` penuh sebagai informational; yang
  gating untuk cupid adalah `boards.py check`, `boards_test.py` (97 test,
  termasuk kewajiban README dts menyebut cupid — sudah ditambah),
  `kconfig-check`, dan build loader.

## Blocker boot di HP (bukan blocker build)

1. **UEFI cupidPkg sudah di-port, belum ter-boot.** `uefi/cupid/` adalah port
   Mu-Silicium blob-free (basis `obaosp/uefi-cupid`, yang terbukti boot di
   cupid untuk UniXNU; adaptasi HakiOS mengikuti pola redwood/mayfly).
   `board.dts` sudah punya `uefi { fd-base = 0xA7000000; fd-size = 0x2A2000;
   header-version = 4; }` (terukur dari `uefi.img` stok). CI membangunnya
   hijau (`build-cupid-uefi`, artifact FD+BootShim; ukuran FD persis
   `0x2A2000`). Yang tersisa sebelum ini bisa dipercaya di HP: ganti
   memory/configuration map hasil-SM8450-ingres dengan `uefiplat.cfg` stok
   cupid dari firmware HP sendiri, taruh `device-tree.dtb` dari
   `vendor_boot` HP ke `firmware/cupid/uefi/`, lalu `fastboot boot` pertama
   (log loader harus bilang `platform cupid`).
2. `loader { fb-base }` dan `platform { io-base; io-size }` diukur dari run
   loader pertama di HP (porting.md langkah 3).
3. Image Darwin butuh IPSW Apple sendiri (tidak pernah di-commit).

## Pakai GitHub Actions

Di fork kamu (branch `cupid`), tab Actions → **build-cupid** → *Run workflow*:
pilih defconfig payload (`phone_first` default) dan `build_kernel=true`.
Artifact `hakios-cupid-<sha>` berisi:

- `mach.development.bcm2837` — kernel (18 MB-an, ditautkan LLVM `ld64.lld`:
  sesuai `Documentation/building.md`, ini kernel *check* yang boot di QEMU,
  bukan kernel final untuk HP yang memakai theos `ld64`)
- `loader.efi`
- `build/images/cupid/` (artifact terpisah `hakios-cupid-image-<sha>`) —
  payload loader+kernel+bootargs, **baru dibuat setelah `board.dts` punya
  `loader { fb-base }`** (loader harus mengenal cupid; terverifikasi lokal
  `tools/image.py` menolak selain itu) dan tanpa `boot.img` selama UEFI
  cupid belum ada

Push ke branch `cupid` dengan perubahan di path cupid juga memicu workflow.

## Langkah berikutnya (berurutan)

1. ~~Port Mu-Silicium `cupidPkg`~~ — selesai di `uefi/cupid/` (CI hijau).
   Berikutnya: ganti memory map ingres dengan `uefiplat.cfg` stok cupid dari
   HP sendiri, ambil `device-tree.dtb` dari `vendor_boot`, taruh ketiganya di
   `firmware/cupid/uefi/`, dan `fastboot boot` pertama dari RAM.
2. Run loader pertama via `fastboot boot` dari RAM → isi `loader { fb-base }`
   + I/O window, build ulang.
3. Boot pertama `BENCH_DEFCONFIG=phone_first` (1 core, semua hardware off,
   software rendering) — cari urutan log di `Documentation/porting.md` langkah 4.
4. Satu per satu sesuai `tools/boards.py status cupid`: TSENS/board
   `thermal { }`, `cpufreq=1`, `ddr=1` (lihat saja) → `ddr=2`, `buttons=1`
   (arbiter SPMI v7 SM8450 belum pernah terlihat di HP mana pun — driver-nya
   hanya membaca dulu), `fb_scan=1`, `backlight=1` → `=2`.
5. Driver part: sentuh **FTS SPI** (`board/fts.c` sudah ada; isi `touch { }`
   dari DTS vendor: SE11 SPI, `fts,irq-gpio`/`fts,reset-gpio`, suplai RPMh)
   — tanpa sentuh HP cuma jadi gambar. GPU Adreno 730 **belum didukung**
   driver A660-family (`board/adreno.c` perlu kerja generasi A7xx, bukan
   sekadar data). Wi-Fi/suara/kamera butuh `ipc { }` + section masing-masing.

Sumber data paket: DTS downstream cupid (decompile, panel dari
`msm_drm.dsi_display0=`), mainline `sm8450.dtsi`/`dispcc-sm8450.c`, dan kernel
vendor Xiaomi SM8450 (`gcc-waipio.c`, `dispcc-waipio.c`). Detail per nilai ada
di `arch/arm64/boot/dts/cupid/README.md`.
