# R06 — s3-console

| Track | Deps | Unlocks | Milestone | Size |
|---|---|---|---|---|
| later | B03, P02, P05, R01 | none | — | M |

**Owns:** the default BIOS video selection in `scripts/build-iso.sh`, S3 framebuffer coldplug policy in `scripts/build-rootfs.sh`, `configs/overlay/app-misc/monolith-base/files/startx` and its package revbump, the corresponding pin in `configs/portage/versions.lock`, the boot instructions in `README.md`, `scripts/boot-test.py` (default label comment) and `configs/overlay/app-misc/monolith-base/files/topics/gui.txt`, `scripts/tests/s3-console.test.sh` the r9 pins in `scripts/tests/advisory-check.test.sh` and `scripts/tests/pages-url.test.sh`, and `docs/evidence/s3-console.md`.
**Resolves:** #157
**Ports from linux-live-iso-factory@b9f533b:** none. B03 and R01 supply the boot entries, coldplug and desktop launcher.
**Study refs:** issue #157, O01's gui mode, D-revbump-on-overlay-change.

## Purpose
On the default BIOS boot, a 486 user can read the bottom lines after the console scrolls, press Enter and run `startx` to get a working `st`. On the experiment CD the Trio accepts the initial VESA mode but its native driver can take over at 8 bpp. The ViRGE BIOS can reject that mode before Linux starts. Both cards need a check at the screen because the shell keeps executing commands even with clipped text.

## Standard mechanism
Use ISOLINUX's boot labels, Linux VGA text and framebuffer consoles, kmod's alias and driver options, and the existing Xfbdev session. Use the stock ISO and 86Box screenshots for the two PCI adapters. QEMU's gui mode selects the serial label with an explicit VESA mode and cannot exercise either S3 BIOS.

## Tests
- **Ported first:** none. O01 already runs the predecessor's gui test.
- **Added:** `scripts/tests/s3-console.test.sh` exercises the display selection with shell fixtures for an existing usable framebuffer, an S3 requiring native graphics, a failed load and a non-S3 machine. Exercise the generated default BIOS stanza with the same test. The visual checks require real emulated boots because a tty transcript loses the scanout and a running window manager can hide a failed client.
- **Baseline:** record the default boot on the unmodified main ISO before changing it. Issue #157 records clipped output and a missing terminal on the experiment CD. Record the ISO digest and outcome per card, including a passing baseline if the current image already handles a case.

## Changes from the port
1. Give the default BIOS path a console that scrolls correctly on both cards. Handle the ViRGE firmware's rejection of VESA 0x314 before the kernel needs a reply. Keep explicit video selections available. Match the F1 reference, boot instructions and boot-test comment to the default. *AC-1, AC-2.*
2. Preserve a usable framebuffer and arrange any required native S3 mode at desktop startup. Check the actual driver and depth after coldplug. Report a failed graphics setup before starting X. A working mode may use indexed colour or true colour. Apply the overlay revision rule to launcher changes and advance the matching lock entry. *AC-1, AC-3, AC-4.*
3. The sole monolith-base ebuild and its lock entry are 0.1.0-r9. This supersedes only the revision in P05-AC-2 and R01’s package check. Retain the exact package count and pin assertions. *AC-1.*

## Gate
- **R06-AC-1** — The display selection retains an already usable framebuffer, prepares graphics on S3 when needed, reports a failed setup and leaves unrelated adapters alone. *Verify:* `make test-unit` runs `scripts/tests/s3-console.test.sh` with the four cases above, plus `advisory-check.test.sh` and `pages-url.test.sh` at r9.
- **R06-AC-2** — On each card the default BIOS entry reaches a fully legible press-Enter message without a mode question, and after Enter the last ten lines of `seq 50` and the shell prompt are complete. *Verify:* record before and after console and scrolling screenshots in `docs/evidence/s3-console.md` or link them there. Use 86Box, Shuttle HOT-433A, 486DX2/66, 32 MiB, IDE CD, Trio64V2/DX and ViRGE 325 in separate cold boots. Record the BIOS and video ROM identifiers, ISO SHA-256 and boot entry. Use no reset command, custom kernel arguments or manual video changes.
- **R06-AC-3** — From each AC-2 shell, plain `startx` opens the session's initial `st` and typing `echo terminal-ready` in it prints the complete response. *Verify:* in the same record include a desktop capture with the response, the active framebuffer name and depth at login and in X, and any client error. The desktop check ends at the working terminal. If the terminal fails, run `DISPLAY=:0 st` over serial to capture its diagnostic.
- **R06-AC-4** — The existing QEMU gui, vga and fbdev-modprobe modes pass on the same candidate ISO. *Verify:* link the three Build job logs in the node PR.

## Risks
- A mode that lets the terminal allocate its palette can still clip scrolled output. Record each observation separately. A BIOS menu timeout can conceal an invalid mode.
- The native S3 driver can replace the boot framebuffer during coldplug. The desktop check covers the first terminal. A console after leaving X may need separate investigation.
