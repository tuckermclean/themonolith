# S3 cold boots on a 486DX2

## 86Box 7.0, BIOS default, 32 MiB

These are integration runs with the browser experiment's Monolith 0.2.0-alpha2 CD.
The second image uses that CD's kernel, initrd and applications, with the BIOS default
and S3 startup changes from R06. The table identifies the two test images by content.

| Image | ISOLINUX default | SHA-256 |
| --- | --- | --- |
| Stock experiment CD | `fb800` | `e419694ea704dac9401ef7ed6ab9c31b082ffa52be5695fbe9a111ec57890f20` |
| R06 experiment CD | `linux` | `90f093401831e99ec1ba8baece1d7dc0ceba09ec92ba38f9f9e371258bfb873a` |

The experiment CD uses commit `314c29d` and keeps the El Torito boot image. Replace the ISOLINUX
default with `linux`, put the overlay's executable `startx` at `/usr/bin/startx`
and install the generated `/etc/modprobe.d/s3fb.conf`. Repack the test squashfs
with gzip level 9 and all-root ownership. This isolates display startup from
the package build, permissions and release checks.

Use the 86Box automation build with a Shuttle HOT-433A (Award
`hot433a_v451pg`, ROM `2A4X5H21.BIN`), a 486DX2/66 with dynamic recompilation
off, 32 MiB RAM, and the ATAPI CD on the secondary master. Cold boot each
card from the same BIOS settings. F1 continues past the missing floppy at
POST. Press Enter at ISOLINUX. Let any firmware timeout expire on the stock
run. Capture the console, press Enter for the shell, then type `seq 50`.
The ViRGE BIOS rejects 0x314 before the stock console comes up. On both
adapters the stock console loses the second digit on scrolled lines.

| PCI adapter and video ROM | Stock | R06 |
| --- | --- | --- |
| Trio64V2/DX, `86c775_2.bin` | [Console](s3-console/trio-before.png) · [Scroll](s3-console/trio-before-scroll.png) | [Console](s3-console/trio-login.png) · [Scroll](s3-console/trio-rows.png) · [Terminal](s3-console/trio-st.png) |
| ViRGE 325, `86c325.bin` | [Mode question](s3-console/virge-mode.png) · [Console](s3-console/virge-before.png) · [Scroll](s3-console/virge-before-scroll.png) | [Console](s3-console/virge-login.png) · [Scroll](s3-console/virge-rows.png) · [Terminal](s3-console/virge-st.png) |

## Terminal check

At the shell run `startx` and type `echo terminal-ready` inside the first
terminal. The response must appear on its own line. Use the serial console
to read `/proc/fb`, `/sys/class/graphics/fb0/bits_per_pixel` and `pidof st`
before and during the session. At login both use VGA text with no registered
framebuffer. In X both report 16 bpp at 800×600. The Trio reports
`0 S3 Trio64V2/DX` and the ViRGE reports `0 S3 Virge`. Both show rows 41 through 50 and the complete command response. The serial console reports an active `st` PID on each adapter.

On the stock Trio the same serial probe identifies the native driver at
8 bpp. `DISPLAY=:0 st` reports `could not allocate color 189`. Starting native graphics at 16 bpp during boot still clipped text.
This is why the test checks scrolling before starting the desktop.
