# bios64-flake: the diagnosis record of issue #115

Issue #115: in CI, the `bios (64)` boot of a `build.yml` ISO failed once, in Build run 44657368653
attempt 1. `perl /usr/lib/cgi-bin/guestbook.cgi` exited 255 while loading the perl modules under
`/usr/lib/perl5/5.42.0/`, and the `CGI.pm param()` check just before it passed. This file lists every CI
`bios (64)` boot of a built ISO from that run to the end of O04-AC-6, says whether the failure has the signature
of #46 (`docs/evidence/uefi-flake.md`) and states the outcome (O04-AC-5).

"A built ISO" here means an ISO built by this repository's `build.yml` (the owner's answer to Q2, issue #115,
comment 7297090860). The boots of rc1, the predecessor's released ISO (`boot-test-rc1.yml`), are not rows. They
are in a separate table of related boots below.

## Outcome

**(b) The cause needs a remedy that change 5 sends to the owner.** The owner decided (issue #115, comment
7297090860): "O04: Q1 (b). Treat the cause as outside the repository: QEMU's 486 emulation or its IDE/ATAPI
handling, under change 5's first kind. Try a QEMU drive option in a probe (for example a different CD-ROM/IDE
setting for the `bios-64` boot) and record the result. If no option removes it, write it up as an upstream QEMU
report in the record."

What the evidence shows, as far as it goes:

- One aligned 32-bit word in guest memory reads as `0x80000000`. In the best-documented failure it is the first
  word of the page that holds `Config.pm` in the guest's page cache. The same file had been read correctly earlier
  in that boot, so either the page changed after a correct read or it was evicted and read again wrongly. In one probe failure the evidence is consistent with a pointer inside perl's own memory read as
  `0x80000000` and dereferenced at offset 8 (a segfault at `0x80000008`).
- The evidence points away from memory pressure (`/proc/meminfo`, read after the failure, shows 44 MB available, no
  OOM line is in the log, and the same corruption repeats at 256 MB). It is not the bytes on the disc (the guest's hash differs from `unsquashfs` of the same ISO, and the
  ISO boots cleanly in other jobs) and not one host CPU model (the failures ran on AMD EPYC 9V45,
  AMD EPYC 7763 and Intel Xeon 6975P-C).
- It is not tied to the QEMU `-cdrom` IDE path: the probe below attaches the ISO behind AHCI and the failures
  continue.
- **The evidence does not separate QEMU's TCG emulation from the guest kernel.** Every failure, #46's `uefi` ones
  included, ran the same kernel version string (`Linux version 6.12.80-i486-monolith`; #46's failing jobs
  [128588754286](https://github.com/tuckermclean/themonolith/actions/runs/42428425660/job/128588754286) and
  [128604973309](https://github.com/tuckermclean/themonolith/actions/runs/42428425660/job/128604973309) run `boot-test.py` with
  `--kernel-version '6.12.80-i486-monolith'`, and in job 128588754286 the `uname -r matches expected kernel` check passes) under QEMU TCG (`toolbox/run` passes no `/dev/kvm` into the container: its line 13 comment says so and its `run` line, 118, adds no device; and the QEMU command lines `scripts/boot-test.py` builds carry no accel option, so QEMU runs its default accelerator, TCG). The evidence is the version string only: #46's failures
  were on B03 PR ISOs whose kernel build was not checked, so the same build or config is not claimed. The QEMU binary (i386 and x86_64), the CPU model (`-cpu 486` and QEMU's
  default), the RAM (64, 256 and 512 MB), the CD-ROM controller (PIIX IDE, ich9-ahci) and the host CPU differ
  between failures. The kernel is this repository's, so the owner's reading that the cause is outside the
  repository is a decision, and the evidence does not prove it.
  **A step before the upstream report is filed.** Every failure ran kernel 6.12.80, so the record cannot tell TCG from the
  guest kernel. Once M04 (kernel 6.12.120) has landed, run a `bios-64` repeat (`boot-test-repeat.yml`, `mode: bios-64`) on a
  `build.yml` ISO with that kernel, and add the result to this record. This has not been done.

No file in the repository is changed for it: there is no fix, by the owner's decision. The fault is still present.
AC-6's 20 consecutive passes (below) do not show that it is gone: the rate is about 1 failure in 41 boots with the
`-cdrom` harness, and at that rate 20 passes in a row are likely (about 60%) with the fault still there. The next
failing `bios (64)` boot carries the same evidence in its job log (change 1 and 2) and its `tool-versions.txt`
holds the CPU. The upstream QEMU report is at the end of this file. The node does not file it; the owner files it.

## The first failure and #46's signature

Attempt 1 of run 44657368653 (row 1) is where #115 starts. `CGI.pm param()` passed. `guestbook.cgi` exited 255.
Only the tail of perl's output was reported, because change 1 was not in place yet: it begins mid-path at
`/perl5/5.42.0/File/Temp.pm line 149.` and goes on with `Compilation failed in require at …/parent.pm line 17`,
`BEGIN failed … CGI/File/Temp.pm line 8`, `… CGI.pm line 5`, `… guestbook.cgi line 20`. The first line of the error was cut off.
O03's change 1 evidence was already in that log: the guest's `sha256sum` of the six files equals the disc's
(the same values as the three main ISOs checked, 45465112644, 45465121626 and 46418947704, which were unpacked with `unsquashfs`), the second run of the command exited 0, and the `dmesg` tail has no
I/O, SQUASHFS or OOM line. There is no `/proc/meminfo` (change 2 came later). The runner CPU is not recorded.

**Does it have #46's signature?** Attempt 1's cut-off output does not say. The failure of job
[142174101745](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101745) (row 20), with this node's evidence, does: perl's output begins
`Unrecognized character \x80; marked by <-- HERE after    <-- HERE near column 4 at /usr/lib/perl5/5.42.0/i486-linux/Config.pm line 1.`
That is the failure of rows 2 and 4 in `docs/evidence/uefi-flake.md`: perl dying on `character \x80 … Config.pm line 1`
in `uefi`. The failing step is the same one (`guestbook.cgi`, after a passing `CGI.pm param()`).

## The failing boot with this node's evidence: job 142174101745

[Run 46510761092](https://github.com/tuckermclean/themonolith/actions/runs/46510761092) boot 3, ISO `061af5ef…` (build 45465121626), `-m 64 -cpu 486`.

- **Head of perl's output (change 1).** The line above, then `Compilation failed in require at …/deprecate.pm line 8`,
  `… if.pm line 15`, `… CGI.pm line 3`, `… guestbook.cgi line 20`. The raw serial bytes of the "after" text are three NUL
  bytes, so the first four bytes perl read were `00 00 00 80`.
- **`/proc/meminfo` (change 2).** MemTotal 55528 kB, MemFree 19980 kB, MemAvailable 44328 kB, Cached 26500 kB,
  no swap. This points away from memory pressure: it was read after the failure, shows 44 MB available, and the
  log has no OOM line (the same corruption also repeats at 256 MB).
- **Hashes (change 3, nine files), compared with `unsquashfs` of the ISO.** Eight equal the disc. `Config.pm` reads
  `53d17bb9e90e8f372cf3baaa2eda2388a0de35e7365641ad3b51044fb1350197`; the disc has
  `b5b9bc412c1affec1e932834361d793d5911522b057558479eeacb220a8e8929`.
- **The wrong `Config.pm` is the disc's `Config.pm` with its first four bytes overwritten by `00 00 00 80`.**
  Nothing else differs: 3207 bytes, the same from byte 5 on. The four bytes are the little-endian 32-bit word
  `0x80000000`. With `Config.pm` extracted from the ISO (`/usr/lib/perl5/5.42.0/i486-linux/Config.pm` in
  `rootfs.squashfs`):

  ```
  (printf '\000\000\000\200'; tail -c +5 Config.pm) | sha256sum
  53d17bb9e90e8f372cf3baaa2eda2388a0de35e7365641ad3b51044fb1350197  -
  ```

  Searches made before this was found, with no match: every file of the squashfs; every 3207-byte window of
  `Config.pm`'s fragment block and its neighbours; the same offset in all 1034 fragment blocks; ISO pieces of
  512 to 4096 bytes over the start of `Config.pm`; all-zero fills.
- **Second run.** It fails the same way (exit 255). `CGI.pm param()`, which loads the same `Config.pm` through
  `if.pm` and `deprecate.pm`, passed earlier in the same boot. That is an inference: either the page was read correctly and then changed, or it was
  evicted and read again wrongly; both fit the evidence. It stayed wrong.
- **`dmesg` tail and the whole serial log.** No SQUASHFS, I/O, ata error or OOM line. The CD-ROM is on ata2, a PATA port, max MWDMA2,
  with a bus-master DMA (bmdma) register, on the PIIX IDE controller (`-cdrom`).
- **Runner CPU.** AMD EPYC 9V45 96-Core Processor.
- The same wrong hash `53d17bb9…` appears in rc1's `bios (256)` failure (related boots, below): a different ISO,
  build and day. #46's `uefi` failures (qemu-system-x86_64, no `-cpu 486`) had the same `Config.pm` `\x80` signature.

Why the `guestbook row independently verified via sqlite3 CLI` check fails after it: the second run of `guestbook.cgi` begins with `rm -f /tmp/guestbook.db`, so
the check reads the db of the second run (`docs/evidence/uefi-flake.md`, #46). In the logs of jobs 142174101745, 142331156560,
142331409760 and 138244346049 the second run fails the same way (Config.pm `\x80`) and the check ends with
`no such table: guestbook`, exit 1. In rows 1 and 60, whose second run exits 0, the same check passes.

## The probe: a QEMU drive option

The owner's decision asked for a drive option tried in a probe. Branch `ci-probe/O04-ahci` at f17defa is this node's
head (64185c8) with one change: `build_bios_cmd` attaches the ISO with
`-device ich9-ahci,id=ahci -drive id=cd,if=none,media=cdrom,file=<iso> -device ide-cd,bus=ahci.0,drive=cd`
instead of `-cdrom <iso>` (the options `build_ahci_cmd` already uses for the `ahci` mode). `-cpu 486`, `-m 64` and
`-boot d` are unchanged. This takes the PIIX IDE controller (its bus-master DMA register) out of the path; the CD is an ATAPI device behind AHCI.
The probe ran 20 boots (rows 48 to 67, two ISOs) in the same hour as dispatches 3 and 4, which had 0 failures in 20.
**It does not remove the fault: 4 of the 20 boots failed.**

- [46555884168 boot 3](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156560) (AMD EPYC 7763): `guestbook.cgi` exit 255, `Unrecognized character \x80 … near column 4 at …/Config.pm line 1`.
  `Config.pm` reads `53d17bb9…` (the same overwrite), the other eight hashes equal the disc, the second run fails the same
  way, MemAvailable 37816 kB, no SQUASHFS, I/O or ata error line.
- [46555884168 boot 6](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156531) (Intel Xeon 6975P-C): `unknown command fires command_not_found_handle`, expected exit 127, got 1.
  It is not a perl check and there is no file evidence; the cause is not shown.
- [46555902145 boot 3](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331408686) (Intel Xeon 6975P-C): `guestbook.cgi` exit 139, `Segmentation fault`; `dmesg`:
  `perl[382]: segfault at 80000008 ip 0822776a sp bfc2e520 error 4 in perl[1df76a,8049000+206000]`. All nine hashes equal the
  disc and the second run exits 0. This is an inference from the fault address: it is consistent with a pointer in perl's own
  memory read as `0x80000000` and dereferenced at offset 8 (`0x80000000 + 8`), the same word in anonymous process memory
  rather than a file page.
- [46555902145 boot 5](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331409760) (Intel Xeon 6975P-C): as boot 3 of 46555884168 (`Config.pm` `53d17bb9…`, second run exit 255, MemAvailable 37896 kB).

What this shows: the fault does not need the PIIX IDE controller, and, if the segfault is the same fault, it is not confined to the page cache. What it
does not show: whether QEMU's TCG or the guest kernel writes the word. No further option was tried, per the
owner's decision. The failure rates are not proof: 1 in 41 boots for the `-cdrom` harness with changes 1 to 4 (the trial
and 40 boots), 4 in 20 for the AHCI probe.

## Boots

Every CI `bios (64)` boot of an ISO built by `build.yml`, from run 44657368653 attempt 1 to the end of AC-6, plus
the probe harness's 20 boots (rows 48 to 67, which are `bios-64` boots of `build.yml` ISOs but not AC-6 boots).
ISO sha256 values are the `sha256sum` of each run's `iso-<run>` artifact (`boot-test.iso`), except for 44657368653 and
45164858750, whose ISO artifacts have expired and whose value is the `iso_sha256` of the run's `attestation-<run>`
artifact. The runner CPU is the `model name` line of the job's `tool-versions.txt`. Rows 1 to 6 ran in `build.yml`
(`boot-test / bios (64)`), the rest in `boot-test-repeat.yml` (`bios-64`). Rows 2 to 67 ran QEMU 10.0.13 (Debian
1:10.0.13+ds-0+deb13u1) and SeaBIOS 1.16.3: QEMU from the job's `tool-versions.txt`, SeaBIOS from the `SeaBIOS (version 1.16.3-debian-1.16.3-2)` banner in the job's serial log. Row 1 has no `tool-versions.txt`, so its versions are an inference: its job and row 2's both downloaded the same toolbox image (artifact `toolbox-44657368653`, ID 14593871778, digest `a1d2251328cfc10d73ba359591ca1cbf360a2120d8c426c3d6163314badd330d`, loaded as `monolith-toolbox:e422387ef6c9`), but row 1's own versions are not recorded. Rows 1 to 6 are the only `build.yml` `bios (64)` boots in that
span: the 22 `build.yml` pull_request runs since 2026-11-20, to the end of AC-6, have no `bios (64)` job (no `full-ci` label).

| # | Job | Workflow, ISO source | ISO sha256 | Runner CPU | Result | Note |
|---|---|---|---|---|---|---|
| 1 | [44657368653 a1](https://github.com/tuckermclean/themonolith/actions/runs/44657368653/job/136052834789) | `build.yml` (tag v0.2.0-alpha1), its own ISO | `eb0cfd936571d6e7a13f8e75d9d0e7b08f5bb165d2f2899f138a66d5338c0979` | not recorded (attempt 1's artifact is no longer served; `ci artifact` returns attempt 2's) | **fail** (guestbook.cgi exit 255) | before O04; O03 change 1 evidence |
| 2 | [44657368653 a2](https://github.com/tuckermclean/themonolith/actions/runs/44657368653/job/136496039579) | `build.yml` re-run of the failed job, same ISO | `eb0cfd936571d6e7a13f8e75d9d0e7b08f5bb165d2f2899f138a66d5338c0979` | Intel(R) Xeon(R) 6975P-C | pass | before O04 |
| 3 | [45164858750 a1](https://github.com/tuckermclean/themonolith/actions/runs/45164858750/job/137666846946) | `build.yml` (main, c21b79a), its own ISO | `8a0b363ce653f94a4e36c8d588849946bd28e5ced5897320e22ebdf0195ef9e5` | Intel(R) Xeon(R) 6975P-C | pass | before O04 |
| 4 | [45465112644 a1](https://github.com/tuckermclean/themonolith/actions/runs/45465112644/job/138708085457) | `build.yml` (main, 4105830), its own ISO | `7e93079262e3aaa4872264b69395cbae9464ad0d5f3bee7e355bd9afbe789f84` | AMD EPYC 7763 64-Core Processor | pass | before O04 |
| 5 | [45465121626 a1](https://github.com/tuckermclean/themonolith/actions/runs/45465121626/job/138711677369) | `build.yml` (main, 563566f), its own ISO | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | pass | before O04 |
| 6 | [46418947704 a1](https://github.com/tuckermclean/themonolith/actions/runs/46418947704/job/141859400762) | `build.yml` (main, 205b08e), its own ISO | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 7763 64-Core Processor | pass | before O04 |
| 7 | [46510068855 boot 1](https://github.com/tuckermclean/themonolith/actions/runs/46510068855/job/142171271638) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 7763 64-Core Processor | pass | O04 changes 1-4; trial dispatch, not counted for AC-6; its artifact is `boot-test-bios-64-46418947704-1` |
| 8 | [46510754153 boot 1](https://github.com/tuckermclean/themonolith/actions/runs/46510754153/job/142173939461) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 1: all 10 pass (count 10) |
| 9 | [46510754153 boot 2](https://github.com/tuckermclean/themonolith/actions/runs/46510754153/job/142173939482) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 1: all 10 pass (count 10) |
| 10 | [46510754153 boot 3](https://github.com/tuckermclean/themonolith/actions/runs/46510754153/job/142173939391) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 9V74 80-Core Processor | pass | AC-6 dispatch 1: all 10 pass (count 10) |
| 11 | [46510754153 boot 4](https://github.com/tuckermclean/themonolith/actions/runs/46510754153/job/142173939436) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 9V74 80-Core Processor | pass | AC-6 dispatch 1: all 10 pass (count 10) |
| 12 | [46510754153 boot 5](https://github.com/tuckermclean/themonolith/actions/runs/46510754153/job/142173939376) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 9V74 80-Core Processor | pass | AC-6 dispatch 1: all 10 pass (count 10) |
| 13 | [46510754153 boot 6](https://github.com/tuckermclean/themonolith/actions/runs/46510754153/job/142173939480) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6973P-C | pass | AC-6 dispatch 1: all 10 pass (count 10) |
| 14 | [46510754153 boot 7](https://github.com/tuckermclean/themonolith/actions/runs/46510754153/job/142173939357) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 1: all 10 pass (count 10) |
| 15 | [46510754153 boot 8](https://github.com/tuckermclean/themonolith/actions/runs/46510754153/job/142173939451) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 9V45 96-Core Processor | pass | AC-6 dispatch 1: all 10 pass (count 10) |
| 16 | [46510754153 boot 9](https://github.com/tuckermclean/themonolith/actions/runs/46510754153/job/142173939231) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 1: all 10 pass (count 10) |
| 17 | [46510754153 boot 10](https://github.com/tuckermclean/themonolith/actions/runs/46510754153/job/142173939463) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 1: all 10 pass (count 10) |
| 18 | [46510761092 boot 1](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101794) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 7763 64-Core Processor | pass | AC-6 dispatch 2 (not counted) |
| 19 | [46510761092 boot 2](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101945) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 2 (not counted) |
| 20 | [46510761092 boot 3](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101745) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 9V45 96-Core Processor | **fail** (guestbook.cgi exit 255; Config.pm `\x80`; the check `guestbook row independently verified via sqlite3 CLI` then also failed (exit 1)) | AC-6 dispatch 2: failing boot, count reset to 0; the other nine pass but are not counted |
| 21 | [46510761092 boot 4](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101844) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 7763 64-Core Processor | pass | AC-6 dispatch 2 (not counted) |
| 22 | [46510761092 boot 5](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101872) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 9V74 80-Core Processor | pass | AC-6 dispatch 2 (not counted) |
| 23 | [46510761092 boot 6](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101755) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 2 (not counted) |
| 24 | [46510761092 boot 7](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101793) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 7763 64-Core Processor | pass | AC-6 dispatch 2 (not counted) |
| 25 | [46510761092 boot 8](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101851) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 2 (not counted) |
| 26 | [46510761092 boot 9](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101965) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 2 (not counted) |
| 27 | [46510761092 boot 10](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101923) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6973P-C | pass | AC-6 dispatch 2 (not counted) |
| 28 | [46555847873 boot 1](https://github.com/tuckermclean/themonolith/actions/runs/46555847873/job/142330972727) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 7763 64-Core Processor | pass | AC-6 dispatch 3: all 10 pass (count 10) |
| 29 | [46555847873 boot 2](https://github.com/tuckermclean/themonolith/actions/runs/46555847873/job/142330972773) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 7763 64-Core Processor | pass | AC-6 dispatch 3: all 10 pass (count 10) |
| 30 | [46555847873 boot 3](https://github.com/tuckermclean/themonolith/actions/runs/46555847873/job/142330972748) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 3: all 10 pass (count 10) |
| 31 | [46555847873 boot 4](https://github.com/tuckermclean/themonolith/actions/runs/46555847873/job/142330972758) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 9V74 80-Core Processor | pass | AC-6 dispatch 3: all 10 pass (count 10) |
| 32 | [46555847873 boot 5](https://github.com/tuckermclean/themonolith/actions/runs/46555847873/job/142330972814) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 3: all 10 pass (count 10) |
| 33 | [46555847873 boot 6](https://github.com/tuckermclean/themonolith/actions/runs/46555847873/job/142330972808) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 9V45 96-Core Processor | pass | AC-6 dispatch 3: all 10 pass (count 10) |
| 34 | [46555847873 boot 7](https://github.com/tuckermclean/themonolith/actions/runs/46555847873/job/142330972855) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 3: all 10 pass (count 10) |
| 35 | [46555847873 boot 8](https://github.com/tuckermclean/themonolith/actions/runs/46555847873/job/142330972830) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 7763 64-Core Processor | pass | AC-6 dispatch 3: all 10 pass (count 10) |
| 36 | [46555847873 boot 9](https://github.com/tuckermclean/themonolith/actions/runs/46555847873/job/142330972829) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 3: all 10 pass (count 10) |
| 37 | [46555847873 boot 10](https://github.com/tuckermclean/themonolith/actions/runs/46555847873/job/142330972866) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 3: all 10 pass (count 10) |
| 38 | [46555865639 boot 1](https://github.com/tuckermclean/themonolith/actions/runs/46555865639/job/142331166200) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 9V74 80-Core Processor | pass | AC-6 dispatch 4: all 10 pass (count 20) |
| 39 | [46555865639 boot 2](https://github.com/tuckermclean/themonolith/actions/runs/46555865639/job/142331166148) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 9V74 80-Core Processor | pass | AC-6 dispatch 4: all 10 pass (count 20) |
| 40 | [46555865639 boot 3](https://github.com/tuckermclean/themonolith/actions/runs/46555865639/job/142331166208) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | INTEL(R) XEON(R) PLATINUM 8573C | pass | AC-6 dispatch 4: all 10 pass (count 20) |
| 41 | [46555865639 boot 4](https://github.com/tuckermclean/themonolith/actions/runs/46555865639/job/142331166249) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 7763 64-Core Processor | pass | AC-6 dispatch 4: all 10 pass (count 20) |
| 42 | [46555865639 boot 5](https://github.com/tuckermclean/themonolith/actions/runs/46555865639/job/142331166361) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 4: all 10 pass (count 20) |
| 43 | [46555865639 boot 6](https://github.com/tuckermclean/themonolith/actions/runs/46555865639/job/142331166209) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 4: all 10 pass (count 20) |
| 44 | [46555865639 boot 7](https://github.com/tuckermclean/themonolith/actions/runs/46555865639/job/142331166142) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 7763 64-Core Processor | pass | AC-6 dispatch 4: all 10 pass (count 20) |
| 45 | [46555865639 boot 8](https://github.com/tuckermclean/themonolith/actions/runs/46555865639/job/142331166191) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 9V74 80-Core Processor | pass | AC-6 dispatch 4: all 10 pass (count 20) |
| 46 | [46555865639 boot 9](https://github.com/tuckermclean/themonolith/actions/runs/46555865639/job/142331166187) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 7763 64-Core Processor | pass | AC-6 dispatch 4: all 10 pass (count 20) |
| 47 | [46555865639 boot 10](https://github.com/tuckermclean/themonolith/actions/runs/46555865639/job/142331166198) | `boot-test-repeat.yml` `bios-64` at 64185c8, [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | pass | AC-6 dispatch 4: all 10 pass (count 20) |
| 48 | [46555884168 boot 1](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156635) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 49 | [46555884168 boot 2](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156682) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 50 | [46555884168 boot 3](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156560) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 7763 64-Core Processor | **fail** (guestbook.cgi exit 255; Config.pm `\x80`; the check `guestbook row independently verified via sqlite3 CLI` then also failed (exit 1)) | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 51 | [46555884168 boot 4](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156628) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 52 | [46555884168 boot 5](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156591) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 9V74 80-Core Processor | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 53 | [46555884168 boot 6](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156531) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | **fail** (`unknown command fires command_not_found_handle`: expected exit 127, got 1) | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 54 | [46555884168 boot 7](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156594) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | INTEL(R) XEON(R) PLATINUM 8573C | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 55 | [46555884168 boot 8](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156553) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | Intel(R) Xeon(R) 6975P-C | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 56 | [46555884168 boot 9](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156579) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 7763 64-Core Processor | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 57 | [46555884168 boot 10](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156606) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704) | `4e60fe14dedef11b41663e43e7c5e671f566370280258d8bff4d2b9c08569cbb` | AMD EPYC 9V45 96-Core Processor | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 58 | [46555902145 boot 1](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331408675) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 9V74 80-Core Processor | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 59 | [46555902145 boot 2](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331408774) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 60 | [46555902145 boot 3](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331408686) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | **fail** (guestbook.cgi exit 139, perl segfault at 0x80000008) | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 61 | [46555902145 boot 4](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331408701) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 9V74 80-Core Processor | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 62 | [46555902145 boot 5](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331409760) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | **fail** (guestbook.cgi exit 255; Config.pm `\x80`; the check `guestbook row independently verified via sqlite3 CLI` then also failed (exit 1)) | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 63 | [46555902145 boot 6](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331408718) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 9V74 80-Core Processor | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 64 | [46555902145 boot 7](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331408728) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 7763 64-Core Processor | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 65 | [46555902145 boot 8](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331408840) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 66 | [46555902145 boot 9](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331408752) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | AMD EPYC 9V74 80-Core Processor | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |
| 67 | [46555902145 boot 10](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331408762) | `boot-test-repeat.yml` `bios-64` at f17defa (probe branch), [build 45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626) | `061af5eff9a4e2a4bd6038bfd026eb08efb6e1547415233c54e8f2773ce33625` | Intel(R) Xeon(R) 6975P-C | pass | AHCI probe harness (ci-probe/O04-ahci at f17defa); not counted for AC-6 |

These are not rows and are left out of the table. The `uefi` trial [46510077857](https://github.com/tuckermclean/themonolith/actions/runs/46510077857/job/142171395032)
(count 1, ISO of build 46418947704, at 64185c8, Intel(R) Xeon(R) 6975P-C, pass) is a `uefi` boot; its artifact
`boot-test-uefi-46418947704-1` is AC-3's `uefi` artifact. AC-3's `bios-64` artifact of an AC-6 run is
`boot-test-bios-64-46418947704-1` of [run 46555847873](https://github.com/tuckermclean/themonolith/actions/runs/46555847873)
(AC-6 dispatch 3; local copy `out/node/O04/ci/round2-art/46555847873-1/`). The trial's (row 7) has the same name. Attempts of a run that failed before booting, or carried over a job unchanged, are not
boots.

## AC-6: 20 consecutive passes

AC-6's Verify counts boots that run in parallel by whole dispatches, in the order they were dispatched: a dispatch adds
its boots to the count only when all of them pass, and a dispatch with a failing boot sets the count back to 0 (its
passing boots are recorded but not counted; the owner approved this in Q3). With changes 1 to 4 in place, at 64185c8:

| Dispatch | Run | ISO | Boots | Count after it |
|---|---|---|---|---|
| trial (not counted) | [46510068855](https://github.com/tuckermclean/themonolith/actions/runs/46510068855) | `4e60fe14…` | 1 pass | none |
| 1 | [46510754153](https://github.com/tuckermclean/themonolith/actions/runs/46510754153) | `4e60fe14…` (build 46418947704) | 10 of 10 pass (rows 8 to 17) | 10 |
| 2 | [46510761092](https://github.com/tuckermclean/themonolith/actions/runs/46510761092) | `061af5ef…` (build 45465121626) | boot 3 fails, 9 pass (rows 18 to 27) | 0 |
| 3 | [46555847873](https://github.com/tuckermclean/themonolith/actions/runs/46555847873) | `4e60fe14…` | 10 of 10 pass (rows 28 to 37) | 10 |
| 4 | [46555865639](https://github.com/tuckermclean/themonolith/actions/runs/46555865639) | `061af5ef…` | 10 of 10 pass (rows 38 to 47) | 20 |

Dispatches 3 and 4 make 20 consecutive passes on two different `build.yml` ISOs, on GitHub-hosted `ubuntu-24.04` runners
through `boot-test-repeat.yml` with `mode: bios-64`. They were dispatched after the failing dispatch 2. No failed job was
re-run. The probe's 20 boots (rows 48 to 67) were dispatched after dispatch 4 and are not counted. Because the fault is
still present, this count is not evidence that it is gone.

## Related boots (not rows, not counted)

`boot-test-rc1.yml` boots the predecessor's released rc1 ISO (sha256
`a96006596b13cc09fa951f54aadc0b816765d783e5d0e40895d7d0945edeb27a`), not a `build.yml` ISO, on the merge refs of PR #121 and PR #137. On the
disc, rc1's `Config.pm` has the same sha256 as the three main ISOs checked (`b5b9bc41…`).

| Run, attempt | Job | Mode | Runner CPU | Result |
|---|---|---|---|---|
| 44974000559 a1 | [137060043982](https://github.com/tuckermclean/themonolith/actions/runs/44974000559/job/137060043982) | bios (64) | not recorded (only attempt 2's artifact is served) | **fail**: `CGI.pm param()` exit 5 and the check `guestbook.cgi inserts + reads back a row via sqlite3` exit 5, the start of each check's output is cut off in the log, and the second runs show "Can't locate XSLoader.pm" at Fcntl.pm line 6, required from File/Temp.pm line 150; then the check `guestbook row independently verified via sqlite3 CLI` exit 1 (`no such table: guestbook`); `dmesg`: `SQUASHFS error: zlib decompression failed, data probably corrupt`, `Failed to read block 0xa0cf929: -5`, `Unable to read inode 0x78c40245`, repeated during the second run, which fails the same way (exit 5); the six hashes equal the disc |
| 44974000559 a2 | [137061866651](https://github.com/tuckermclean/themonolith/actions/runs/44974000559/job/137061866651) | bios (64) | AMD EPYC 7763 64-Core Processor | pass |
| 45334712846 a1 | [138244345991](https://github.com/tuckermclean/themonolith/actions/runs/45334712846/job/138244345991) | bios (64) | AMD EPYC 7763 64-Core Processor (from `art-45334712846-bios64m`) | pass; attempt 2 lists this job carried over (job 138248271509, a byte-identical log), so it is one boot |
| 45341765946 a1 | [138267504553](https://github.com/tuckermclean/themonolith/actions/runs/45341765946/job/138267504553) | bios (64) | Intel(R) Xeon(R) 6975P-C | pass |
| 45334712846 a1 | [138244346049](https://github.com/tuckermclean/themonolith/actions/runs/45334712846/job/138244346049) | bios (256) | not recorded (attempt 2's artifact: Intel(R) Xeon(R) 6975P-C) | **fail** (the owner's addition; `guestbook.cgi` exit 255, then the check `guestbook row independently verified via sqlite3 CLI` also failed, exit 1): see below |
| 46553185867 a1 | [142322359425](https://github.com/tuckermclean/themonolith/actions/runs/46553185867/job/142322359425) | bios (64) | AMD EPYC 9V45 96-Core Processor (from `art-46553185867-bios64m`) | pass (PR #137's merge ref, created 2026-12-01 01:25Z, before the end of AC-6; rc1 ISO `a96006596b13…`, the run's `iso-sha256` input; the run's overall conclusion was failure, from another job) |

The `bios (256)` failure (the owner's addition, issue #115, comment 7141539854): on PR #121's head 3fdbb95, `-m 256 -cpu 486`,
`guestbook.cgi` failed with "Unrecognized character \x80; … near column 4 at /usr/lib/perl5/5.42.0/i486-linux/Config.pm line 1."
That is #46's signature. `CGI.pm param()` passed before it, and the second run failed the same way. The guest's `Config.pm`
sha256 was `53d17bb9e90e8f372cf3baaa2eda2388a0de35e7365641ad3b51044fb1350197`, and `unsquashfs` of rc1's squashfs gives
`b5b9bc412c1affec1e932834361d793d5911522b057558479eeacb220a8e8929`. The job was re-run and passed. **A 256 MB failure that
repeats on a second run points away from memory pressure and toward the bytes the guest reads.** The hash is the same as the
one in the 64 MB failure above, on a different ISO, build and day.

rc1's `bios (64)` failure shows a different message, a zlib error in squashfs. A stray write into a buffer that is still
compressed could give that error; the evidence does not show that this is the same fault.

## Upstream QEMU report (to be filed by the owner)

Not filed by this node. To file at https://gitlab.com/qemu-project/qemu/-/issues, as written below. The owner files it.

**Before filing:** the record cannot tell TCG from the guest kernel (every failure ran 6.12.80). Once M04 (kernel 6.12.120) has landed,
run a `bios-64` repeat (`boot-test-repeat.yml`, `mode: bios-64`) on a `build.yml` ISO with that kernel, and add the result to this record
and to the report below. This has not been done.

**Title:** TCG: an aligned 32-bit word in guest RAM intermittently reads as 0x80000000 (i486 guest, Linux 6.12.80)

**Environment**

- QEMU 10.0.13 (Debian 1:10.0.13+ds-0+deb13u1), `qemu-system-i386`, TCG (the container is given no `/dev/kvm` and the command line has no accel option, so QEMU uses its default, TCG), `-cpu 486 -m 64` (also `-m 256`), SeaBIOS 1.16.3,
  `-cdrom <iso> -boot d`, serial console. A second variant attaches the CD behind
  `-device ich9-ahci,id=ahci -drive id=cd,if=none,media=cdrom,file=<iso> -device ide-cd,bus=ahci.0,drive=cd`.
- Guest: Linux 6.12.80 built for i486 (musl, `i486-linux-musl-gcc 15.3.1`), a squashfs root on an ISO9660 CD, perl 5.42.0.
- Host: GitHub-hosted `ubuntu-24.04` runners, AMD EPYC 7763, 9V45, 9V74 and Intel Xeon 6975P-C, 8573C (not one model).
  Also seen with `qemu-system-x86_64`, OVMF, QEMU's default CPU and 512 MB (the same kernel version string, 6.12.80-i486-monolith), in issue #46 of this project.

**Symptom.** Shortly after boot, while perl compiles a CGI script, an aligned 32-bit word in guest RAM reads as `0x80000000`.
Seen as (1) the first four bytes of a page-cache page of a 3207-byte file, which perl then reads as `00 00 00 80` ("Unrecognized
character \x80 … Config.pm line 1"). The file's hash in the guest differs from the disc's only in those four bytes, and the same file read
correctly earlier in the same boot; and (2) what is consistent with a pointer inside perl's own memory read as that word ("segfault at 80000008 … error 4", a read at
`0x80000000 + 8`). There is no I/O, SQUASHFS, ata or OOM message, and `/proc/meminfo`, read after the failure, shows 44 MB available.

**Rate.** Intermittent: 1 in 41 boots with the PIIX IDE `-cdrom`, 4 in 20 with ich9-ahci (one of the 4 failed in another way and its
cause is not shown). The same ISO boots cleanly many times.

**To reproduce.** Dispatch `boot-test-repeat.yml` in https://github.com/tuckermclean/themonolith with `mode: bios-64` on the ISO of a
`build.yml` run (for example build run 46418947704 or 45465121626), or run `make test-boot MODE=bios RAM_MB=64 ISO=<iso>` with the
`toolbox/run` container. Failing jobs: [142174101745](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101745),
[142331156560](https://github.com/tuckermclean/themonolith/actions/runs/46555884168/job/142331156560), [142331408686](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331408686),
[142331409760](https://github.com/tuckermclean/themonolith/actions/runs/46555902145/job/142331409760), and the `bios (256)` job [138244346049](https://github.com/tuckermclean/themonolith/actions/runs/45334712846/job/138244346049).

**Points away from memory pressure.** `/proc/meminfo`, read after the failure, shows 44 MB available at 64 MB, no OOM line is in the
log, and the same corruption happens at 256 MB.

**Ruled out.** The bytes on the disc (they are the same, the guest reads others); the host CPU model; the CD-ROM controller
(PIIX IDE and AHCI both fail).

**Open question.** Whether QEMU's TCG emulation or the guest kernel writes the word. The evidence does not separate them: the kernel
version string is the same in every failure, and that is all that is known of it. Any hint of what writes `0x80000000` (the value is the flags/length dword of a last IDE PRD entry for
a 64 KiB transfer, but the AHCI failures show it does not need the PIIX IDE controller, and the logs do not show that a PRD table was used) is welcome.

## Runs

- Failing boot with this node's evidence: [46510761092](https://github.com/tuckermclean/themonolith/actions/runs/46510761092) (job [142174101745](https://github.com/tuckermclean/themonolith/actions/runs/46510761092/job/142174101745)).
- AC-6: [46510754153](https://github.com/tuckermclean/themonolith/actions/runs/46510754153), [46510761092](https://github.com/tuckermclean/themonolith/actions/runs/46510761092), [46555847873](https://github.com/tuckermclean/themonolith/actions/runs/46555847873), [46555865639](https://github.com/tuckermclean/themonolith/actions/runs/46555865639). All
  were dispatched at 64185c8 on `node/O04-bios64-perl-flake`.
- Trials: [46510068855](https://github.com/tuckermclean/themonolith/actions/runs/46510068855) (`bios-64`, 1 boot) and [46510077857](https://github.com/tuckermclean/themonolith/actions/runs/46510077857) (`uefi`, 1 boot).
- Probe (`ci-probe/O04-ahci` at f17defa): [46555884168](https://github.com/tuckermclean/themonolith/actions/runs/46555884168), [46555902145](https://github.com/tuckermclean/themonolith/actions/runs/46555902145).
- Build runs that made the ISOs: [44657368653](https://github.com/tuckermclean/themonolith/actions/runs/44657368653), [45164858750](https://github.com/tuckermclean/themonolith/actions/runs/45164858750), [45465112644](https://github.com/tuckermclean/themonolith/actions/runs/45465112644),
  [45465121626](https://github.com/tuckermclean/themonolith/actions/runs/45465121626), [46418947704](https://github.com/tuckermclean/themonolith/actions/runs/46418947704).
- Related (rc1): [44974000559](https://github.com/tuckermclean/themonolith/actions/runs/44974000559), [45334712846](https://github.com/tuckermclean/themonolith/actions/runs/45334712846), [45341765946](https://github.com/tuckermclean/themonolith/actions/runs/45341765946), [46553185867](https://github.com/tuckermclean/themonolith/actions/runs/46553185867).

