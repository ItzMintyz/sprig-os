# Sprig installation plan

## Is installation possible?

Yes. Sprig can eventually be installed to a physical disk or USB drive. The current 0.1 bootstrap is not an installer, however. It boots a small floppy-emulation image from an El Torito ISO and runs entirely in BIOS real mode.

At present:

- There is no partition editor.
- There is no general hard-disk storage driver.
- There is no Sprig filesystem to create or mount.
- There is no installer that copies an operating system onto a target.
- The current Stage 1 loader assumes a floppy-style CHS layout.

The current `install` shell command is intentionally informational. It does not write to disks.

## Required subsystems

A real installer depends on these components:

1. **Disk discovery and I/O:** enumerate supported disks and read/write sectors reliably.
2. **Partition handling:** inspect GPT and/or MBR layouts and create the selected layout.
3. **Filesystem:** create and verify the filesystem used by Sprig.
4. **System image:** define the files, kernel, drivers, services, and desktop that make up an installed system.
5. **Boot installation:** install a boot path for the selected firmware mode.
6. **Installer UI:** show target disks, explain which data will be erased, obtain explicit confirmation, perform installation, and report errors.
7. **First boot:** discover hardware, initialize the installed system, and provide initial configuration.

## Proposed installation flow

1. Boot Sprig from USB or optical media in a live environment.
2. Run `install`.
3. Display detected disks, their sizes, and existing partition tables.
4. Require the user to select a target disk explicitly.
5. Show a clear summary of every partition or filesystem change.
6. Require a separate confirmation before destructive writes.
7. Create the chosen partition layout and Sprig filesystem.
8. Copy the system image and configuration to the target.
9. Install the appropriate BIOS or UEFI boot files.
10. Verify the result and ask the user to reboot after removing the installation media.

The installer must never select a disk and erase it automatically.

## Firmware support strategy

The current prototype uses legacy BIOS. The first disk installer should target a defined BIOS layout and boot method. UEFI support is a separate milestone requiring an EFI System Partition and a UEFI-compatible loader. Both modes can be supported eventually, but they should not be mixed into the first installer implementation.

## Safe development policy

Early installer development should use disposable QEMU disk images. Do not test partitioning or formatting against a host machine's real disk. A successful build is not proof that an installer is safe; disk-write paths need automated tests and explicit confirmation gates.
