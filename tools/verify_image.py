#!/usr/bin/env python3
"""Verify the layout of a built Sprig BIOS floppy image."""

from __future__ import annotations

import sys
from pathlib import Path


FLOPPY_SIZE = 1_474_560
SECTOR_SIZE = 512
STAGE2_SIZE = 16 * SECTOR_SIZE
KERNEL_OFFSET = 18 * SECTOR_SIZE
KERNEL_SIZE = 8 * SECTOR_SIZE
BOOT_SIGNATURE = b"\x55\xAA"


def fail(message: str) -> None:
    raise SystemExit(f"image check failed: {message}")


def main() -> None:
    if len(sys.argv) != 5:
        fail("usage: verify_image.py IMAGE BOOT_BIN STAGE2_BIN KERNEL_BIN")

    image_path, boot_path, stage2_path, kernel_path = map(Path, sys.argv[1:])

    try:
        image = image_path.read_bytes()
        boot = boot_path.read_bytes()
        stage2 = stage2_path.read_bytes()
        kernel = kernel_path.read_bytes()
    except OSError as exc:
        fail(str(exc))

    if len(image) != FLOPPY_SIZE:
        fail(f"expected a 1.44 MiB image, got {len(image)} bytes")

    if len(boot) != SECTOR_SIZE:
        fail(f"boot sector must be 512 bytes, got {len(boot)}")

    if boot[-2:] != BOOT_SIGNATURE:
        fail("boot sector is missing the 0x55AA signature")

    if len(stage2) != STAGE2_SIZE:
        fail(f"Stage 2 must be {STAGE2_SIZE} bytes, got {len(stage2)}")

    if len(kernel) != KERNEL_SIZE:
        fail(f"kernel must be {KERNEL_SIZE} bytes, got {len(kernel)}")

    if image[:SECTOR_SIZE] != boot:
        fail("boot sector in the disk image does not match boot.bin")

    if image[SECTOR_SIZE:SECTOR_SIZE + STAGE2_SIZE] != stage2:
        fail("Stage 2 in sectors 2-17 does not match stage2.bin")

    if image[KERNEL_OFFSET:KERNEL_OFFSET + KERNEL_SIZE] != kernel:
        fail("kernel in sectors 19-26 does not match kernel.bin")

    print("Sprig image layout verified.")
    print("  image:       1.44 MiB")
    print("  boot sector: 512 bytes, valid 0x55AA signature")
    print("  Stage 2:     8192 bytes at sectors 2-17")
    print("  kernel:      4096 bytes at sectors 19-26")


if __name__ == "__main__":
    main()
