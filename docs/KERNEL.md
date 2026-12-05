# Sprig kernel architecture

## Kernel selection

The shell command kernel probes the processor before choosing an entry path:

- If CPUID, PAE, and x86-64 long mode are available, Sprig loads the 64-bit kernel.
- Otherwise, Sprig loads the 32-bit protected-mode compatibility kernel.

PAE is required to enter x86-64 long mode. It is not required for the 32-bit kernel.

## Disk and memory layout

| Sectors | Payload | Load address |
| --- | --- | --- |
| 1 | Stage 1 boot sector | 0x7C00 |
| 2-17 | Stage 2 bootstrap | 0x8000 |
| 18 | Reserved | — |
| 19-26 | x86-64 kernel | 0x10000 |
| 27-34 | x86 compatibility kernel | 0x12000 |

Both kernel payloads are exactly 4096 bytes. The loader uses fixed CHS reads for the project's 1.44 MiB floppy image; it is not a general-purpose disk loader.

## 32-bit compatibility kernel

The compatibility kernel enters flat 32-bit protected mode using the bootstrap GDT. It uses a temporary stack below 1 MiB, writes directly to VGA text memory, and halts. Paging is disabled, so it does not require PAE or long-mode support.

This is a bring-up kernel, not a complete 32-bit operating system. It has no IDT, memory manager, scheduler, or general device drivers.

## 64-bit kernel

The 64-bit path checks CPUID leaf 1 PAE support and extended CPUID long-mode support. It then enables A20, enters protected mode, enables PAE, creates a minimal PML4 -> PDPT -> page-directory hierarchy, sets IA32_EFER.LME, enables paging, and enters long mode.

The initial page tables identity-map only the first 2 MiB using a 2 MiB page. The x86-64 kernel writes directly to VGA text memory and halts.

## Explicit non-goals

- No GUI or desktop environment.
- No filesystem or installer.
- No scheduler or process model.
- No IDT or exception handlers.
- No physical or virtual memory allocator.
- No general disk, keyboard, PCI, USB, or network drivers.
- No UEFI boot path.

## Next kernel milestones

1. Add a 64-bit IDT and exception handlers.
2. Add serial diagnostics and kernel panic reporting.
3. Detect physical memory and implement a physical page allocator.
4. Establish kernel virtual-memory management.
5. Add timer and interrupt-controller support.
6. Define stable kernel interfaces for future drivers.
