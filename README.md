# Sprig OS

Sprig is an independent operating-system project targeting x86-64 PCs. Its early development begins with a small BIOS bootstrap written in NASM assembly.

This repository is the home of Sprig itself. BareOS is a separate project and is used only as a reference for experiments and lessons learned.

## Current status

The initial milestone is a two-stage legacy-BIOS boot prototype:

- **Stage 1:** a 512-byte boot sector that loads Stage 2 from a 1.44 MiB floppy image.
- **Stage 2:** a 16-bit real-mode environment with basic BIOS screen and keyboard services and a small command interpreter.
- **Kernel handoff:** the `kernel` command loads the native kernel, checks CPU support, enters protected mode, sets up minimal paging, and transitions into x86-64 long mode.
- **Kernel:** a 64-bit entry point that writes directly to VGA text memory and halts.

The 16-bit code is a bootstrap, not Sprig's intended execution environment. The long-term target is x86-64. Protected mode and long mode will be introduced in later milestones.

## Build requirements

On Debian or Ubuntu:

```sh
sudo apt install nasm make python3 xorriso qemu-system-x86
```

Build and verify the floppy image:

```sh
make
make check
```

Boot the floppy image in QEMU:

```sh
make run

At the Sprig shell prompt, enter `kernel` to test the native kernel.
```

Build a bootable legacy-BIOS ISO:

```sh
make iso
```

Generated files:

- `build/sprig.img` — 1.44 MiB floppy image.
- `build/sprig.iso` — ISO with an El Torito 1.44 MiB floppy-emulation boot entry.

The ISO is intended for legacy BIOS booting. It is not UEFI-bootable.

## Disk layout

The floppy image uses this layout:

| Sector range | Contents |
| --- | --- |
| 1 | Stage 1 boot sector (512 bytes) |
| 2–17 | Stage 2 (8192 bytes) |
| 19–26 | Kernel (4096 bytes) | 0x10000 |
| 18 | Reserved |\n| 19–26 | Kernel (4096 bytes) | 0x10000 |\n| 27 onward | Reserved |

Stage 1 uses BIOS CHS reads for this deliberately simple floppy-image layout. This is not yet a general hard-disk or UEFI bootloader.

## Kernel design

See [docs/KERNEL.md](docs/KERNEL.md) for the handoff sequence, memory layout, limitations, and next kernel milestones.

## Development principles

- Keep the kernel, boot code, and userspace clearly separated.
- Prefer small, testable milestones.
- Document hardware assumptions instead of hiding them.
- Do not silently inherit another operating system's kernel or userspace.
- Treat every boot transition as an explicit interface.

## Roadmap

1. Establish a reproducible BIOS boot image.
2. Add a 32-bit protected-mode transition.
3. Establish CPU feature detection, paging, and a 64-bit long-mode entry.
4. Introduce the native x86-64 kernel entry and interrupt infrastructure.
5. Build memory management, device drivers, and native userspace.

## Continuous integration

Every push to `main` assembles the boot stages and kernel, checks the floppy-image layout, builds the ISO, and publishes the ISO as a GitHub Actions artifact.

## Shell commands

The current bootstrap provides `help`, `clear`, `ver`, `echo`, `mem`, `time`, `date`, `cpu`, `disk`, `install`, `reboot`, and `halt`. The `install` command currently reports that installation is not implemented and does not modify disks.

See [docs/COMMANDS.md](docs/COMMANDS.md) for the planned command interface and implementation status.

## Installation

Installation is a planned feature, not part of the current bootstrap. The current ISO boots a floppy-emulation image and has no partitioning, filesystem creation, general hard-disk driver, or installer. See [docs/INSTALLATION.md](docs/INSTALLATION.md) for the proposed installation design and required subsystems.
