# Sprig OS

Sprig is an independent operating-system project targeting x86 PCs, with x86-64 as its primary architecture. Its bootstrap is written in NASM assembly.

## Current status

The legacy-BIOS prototype contains:

- **Stage 1:** a 512-byte boot sector.
- **Stage 2:** a 16-bit real-mode monitor and command interpreter.
- **x86-64 kernel:** selected when CPUID, PAE, and long mode are supported.
- **32-bit kernel:** selected automatically when x86-64 requirements are unavailable.

Both kernels currently write a status screen directly to VGA text memory and halt. Neither kernel uses BIOS services after the protected-mode handoff.

## Build

Install the tools on Debian or Ubuntu:

    sudo apt install nasm make python3 xorriso qemu-system-x86

Build and verify the disk image:

    make clean
    make check

Create the legacy-BIOS ISO:

    make iso

Run normally in QEMU:

    make run

Emulate an older 486-class CPU to test the 32-bit fallback:

    make run-32

At the Sprig shell prompt, enter:

    kernel

The kernel command selects the best supported native mode. The run-32 target is intended to exercise the compatibility kernel on a CPU model without CPUID/PAE.

## Disk layout

| Sectors | Payload | Load address |
| --- | --- | --- |
| 1 | Boot sector | 0x7C00 |
| 2-17 | Stage 2 | 0x8000 |
| 18 | Reserved | — |
| 19-26 | x86-64 kernel | 0x10000 |
| 27-34 | 32-bit kernel | 0x12000 |

The image is a 1.44 MiB floppy image wrapped in an El Torito floppy-emulation ISO. It supports legacy BIOS only, not UEFI.

## Kernel design

See [docs/KERNEL.md](docs/KERNEL.md) for architecture selection, boot handoff, memory layout, and limitations.

## Roadmap

1. Stabilize both protected-mode entry paths.
2. Add IDT and exception handlers.
3. Add serial diagnostics and panic reporting.
4. Detect physical memory and add page allocation.
5. Establish virtual-memory management.
6. Add timer and interrupt-controller support.
7. Define kernel interfaces for device drivers.

## Installation

Installation is not implemented. The current build has no partition editor, filesystem, general disk driver, or installer. Test using virtual machines and disposable disk images.
