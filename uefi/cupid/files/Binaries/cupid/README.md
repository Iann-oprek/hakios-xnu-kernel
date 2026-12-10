# Binaries/cupid — intentionally empty (blob-free port)

The working cupidport is blob-free, like the mayfly/K60 ports: no vendor DXE
drivers are loaded (`CUPID_VENDOR_HW = 0` in `cupid.dsc`), `SimpleFbDxe`
publishes a GOP on ABL's scan-out framebuffer, and the HakiOS loader/kernel
drive the hardware themselves. On mayfly the vendor drivers were a dead end
(`ClockDxe` stops the panel, `PmicDxe` takes a synchronous external abort) —
see `hakios-mayfly` FINDINGS if you want to retry them here.

If an experiment needs the stock drivers, extract them from your own phone's
`xbl.img`/`uefi.elf` with UEFIReader (the way Project Silicium ships them for
other phones) into this directory. Never commit them: they are Xiaomi's/
Qualcomm's binaries. This directory exists so `build_uefi.py` finds the
`Binaries` submodule path the platform expects.
