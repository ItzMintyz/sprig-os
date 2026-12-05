# Sprig kernel milestone: x86-64 entry

## Scope

This milestone establishes a native 64-bit execution path. It is deliberately not a GUI, shell, userspace, or full hardware-support milestone.

The Stage 2 environment remains a 16-bit BIOS shell. Its kernel command loads the kernel payload and transfers control to the native kernel. A successful handoff does not return to the BIOS shell.

## Disk and memory layout

| Sectors | Payload | Load address |
| --- | --- | --- |
| 1 | Stage 1 boot sector | 0x7C00 |
| 2-17 | Stage 2 bootstrap | 0x8000 |
| 19-26 | Native kernel | 0x10000 |

The kernel payload is currently exactly 8192 bytes. The Stage 2 loader uses a CHS read of sectors 19-26, which is valid for this fixed 1.44 MiB floppy layout. It is not a general-purpose disk-loading implementation.

## Handoff sequence

1. Check CPUID availability.
2. Check CPUID leaf 1 PAE support.
3. Check extended CPUID leaf 0x80000001 long-mode support.
4. Load the 4096-byte kernel payload at physical address 0x10000.
5. Enable the A20 line through the fast A20 gate.
6. Load a GDT containing 32-bit code, flat data, and 64-bit code descriptors.
7. Set CR0.PE and enter 32-bit protected mode.
8. Enable CR4.PAE.
9. Build a minimal PML4 -> PDPT -> page-directory hierarchy.
10. Identity-map physical memory from 0 through 2 MiB using one 2 MiB page.
11. Set CR3 to the PML4 and set IA32_EFER.LME.
12. Set CR0.PG and far-jump into the 64-bit code segment.
13. Set a 64-bit stack and jump to the kernel at 0x10000.

## Current kernel behavior

The x86-64 entry clears the VGA text buffer, prints basic status information, and halts with interrupts disabled. The kernel does not call BIOS services.

The initial page table is intentionally minimal. It makes the kernel image, low-memory bootstrap data, stack, and VGA text buffer addressable. It is not a physical memory manager and does not discover the machine's actual RAM map.

## Explicit non-goals for this milestone

- No GUI or desktop environment.
- No filesystem or installer.
- No scheduler or process model.
- No IDT or interrupt handlers.
- No physical or virtual memory allocator.
- No general disk, keyboard, PCI, USB, or network drivers.
- No UEFI boot path.

## Next kernel milestones

1. Install a 64-bit IDT and exception handlers.
2. Add serial output for diagnostics and panic reporting.
3. Detect physical memory and implement a physical page allocator.
4. Establish kernel virtual-memory management.
5. Add timer and interrupt-controller support.
6. Introduce a small kernel heap and a defined driver interface.

## Testing

Run make clean, make check, and make iso. Boot the floppy image in QEMU, type kernel at the Sprig prompt, and verify that the native status screen appears.

A successful assemble or image-layout check does not by itself prove that the CPU transition works. The kernel handoff must also be exercised in an emulator before treating this milestone as a known-good release.
