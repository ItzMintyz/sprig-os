# Sprig OS

Sprig is an independent operating-system project targeting x86-64 PCs. Its early development begins with a small BIOS bootstrap written in NASM assembly.

This repository is the home of Sprig itself. BareOS is a separate project and is used only as a reference for experiments and lessons learned.

## Current status

The initial milestone is a two-stage legacy-BIOS boot prototype:

- **Stage 1:** a 512-byte boot sector that loads Stage 2 from a 1.44 MiB floppy image.
- **Stage 2:** a 16-bit real-mode environment with basic screen and keyboard services and a small command interpreter.

The 16-bit code is a bootstrap, not Sprig's intended execution environment. The long-term target is x86-64. Protected mode and long mode will be introduced in later milestones.

## Build requirements

On Debian or Ubuntu:

```sh
sudo apt install nasm make python3 qemu-system-x86
```

Build and verify the disk image:

```sh
make
make check
```

Boot it in QEMU:

```sh
make run
```

The generated image is `build/sprig.img`.

## Disk layout

The first release uses a 1.44 MiB floppy image:

| Sector range | Contents |
| --- | --- |
| 1 | Stage 1 boot sector (512 bytes) |
| 2–9 | Stage 2 (4096 bytes) |
| 10 onward | Reserved |

Stage 1 uses BIOS CHS reads for this deliberately simple floppy-image layout. This is not yet a general hard-disk or UEFI bootloader.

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
