# S3 cold boots on a 486DX2

## 86Box 7.0, BIOS default, 32 MiB

The [main Build run](https://github.com/tuckermclean/themonolith/actions/runs/50773774830)
at `339cb4b` produced the unmodified baseline (`iso-50773774830`, artifact
17427448292). Both adapters reach a readable prompt after any mode timeout
and show 41 through 50 intact on this image. Both enter X at **8 bpp**
with no running `st`. The ViRGE still asks for a mode.

| Main adapter | Shell | Scroll | Desktop after typing the probe |
| --- | --- | --- | --- |
| Trio64V2/DX | [Prompt](s3-console/trio-main-login.png) | [Rows](s3-console/trio-main-rows.png) | [No terminal](s3-console/trio-main-st.png) |
| ViRGE | [Mode question](s3-console/virge-main-video.png) · [Prompt](s3-console/virge-main-login.png) | [Rows](s3-console/virge-main-rows.png) | [No terminal](s3-console/virge-main-st.png) |

Each main line below is the serial console in X from
`cat /proc/fb; cat /sys/class/graphics/fb0/bits_per_pixel; pidof st`.
`pidof` prints nothing.

```
Trio:   0 S3 Trio64V2/DX
        8
ViRGE:  0 S3 Virge
        8
```

## Candidate CD from CI

The `full-ci` [Build run 51746588171](https://github.com/tuckermclean/themonolith/actions/runs/51746588171)
at `1dd23d7ce9aba7d3e1f86b269cb37fab42c76f75` built
[ISO artifact 17833928255](https://github.com/tuckermclean/themonolith/actions/runs/51746588171/artifacts/17833928255),
SHA-256 `2fef5b49b53ccf3149f9f6009183d8292e18322e18a9e8aaa156467800025f60`.
The ISO was booted as published, with no repack, from the `linux` entry. Its
banner reads `20260811-c52d5eb`: `c52d5eb` is the merge of `1dd23d7` into
`339cb4b` and has the same tree as `1dd23d7`.

The same Build run passed [`gui`](https://github.com/tuckermclean/themonolith/actions/runs/51746588171/job/159980551171),
[`vga-models`](https://github.com/tuckermclean/themonolith/actions/runs/51746588171/job/159980551253),
[`fbdev-modprobe`](https://github.com/tuckermclean/themonolith/actions/runs/51746588171/job/159980551242)
and [attestation](https://github.com/tuckermclean/themonolith/actions/runs/51746588171/job/159982053503).

Both cards reach the full press-Enter line in VGA text with no registered
framebuffer: `/proc/fb` is empty and `bits_per_pixel` does not exist. After
`startx` the serial console reads:

| Candidate adapter | `/proc/fb` | `bits_per_pixel` | `pidof st` | Shell | Scroll | Terminal |
| --- | --- | --- | --- | --- | --- | --- |
| Trio64V2/DX | `0 S3 Trio64V2/DX` | 16 | 234 | [Prompt](s3-console/trio-ci-login.png) | [Rows](s3-console/trio-rows.png) | [Terminal](s3-console/trio-st.png) |
| ViRGE | `0 S3 Virge` | 16 | 233 | [Prompt](s3-console/virge-ci-login.png) | [Rows](s3-console/virge-rows.png) | [Terminal](s3-console/virge-st.png) |

The candidate's `rows` and `st` captures are byte-identical to the repack's, so
the table links the files already committed for them.

## Experiment CDs

The clipping report comes from the browser experiment's 0.2.0-alpha2
disc. The two experiment runs share its kernel, initrd and X applications.
The R06 experiment delays native graphics until the terminal session.

| Image | ISOLINUX default | SHA-256 |
| --- | --- | --- |
| Main ISO | `fb800` | `f43ad20c6d202c7a8712f263f4aab9e23a187589aeb62f157d9b5216588d6983` |
| Stock experiment CD | `fb800` | `e419694ea704dac9401ef7ed6ab9c31b082ffa52be5695fbe9a111ec57890f20` |
| R06 experiment CD | `linux` | `90f093401831e99ec1ba8baece1d7dc0ceba09ec92ba38f9f9e371258bfb873a` |

Only the R06 experiment uses the startup files of `314c29d`. Keep the El Torito boot image. Replace the ISOLINUX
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

| PCI adapter and video ROM | Stock | R06 repack |
| --- | --- | --- |
| Trio64V2/DX, `86c775_2.bin` | [Console](s3-console/trio-before.png) · [Scroll](s3-console/trio-before-scroll.png) | [Console](s3-console/trio-login.png) · [Scroll](s3-console/trio-rows.png) · [Terminal](s3-console/trio-st.png) |
| ViRGE 325, `86c325.bin` | [Mode question](s3-console/virge-mode.png) · [Console](s3-console/virge-before.png) · [Scroll](s3-console/virge-before-scroll.png) | [Console](s3-console/virge-login.png) · [Scroll](s3-console/virge-rows.png) · [Terminal](s3-console/virge-st.png) |

## Terminal check

This check ran on the R06 repack and, as tabled above, on the candidate CD.

At the shell run `startx` and type `echo terminal-ready` inside the first
terminal. The response must appear on its own line. Use the serial console
to read `/proc/fb`, `/sys/class/graphics/fb0/bits_per_pixel` and `pidof st`
before and during the session. At login both use VGA text with no registered
framebuffer. In X both report 16 bpp at 800×600. The Trio reports
`0 S3 Trio64V2/DX` and the ViRGE reports `0 S3 Virge`. Both show rows 41 through 50 and the complete command response. The serial console reports an active `st` PID on each adapter.

On the alpha2 Trio, issue #157 records the native driver at
8 bpp. `DISPLAY=:0 st` reports `could not allocate color 189`.
