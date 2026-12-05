#!/usr/bin/env python3
"""Verify the layout of a built Sprig BIOS floppy image."""

from __future__ import annotations

import sys
from pathlib import Path


FLOPPY_SIZE = 1_474_560
SECTOR_SIZE = 512
STAGE2_OFFSET = SECTOR_SIZE
STAGE2_SIZE = 16 * SECTOR_SIZE
KERNEL64_OFFSET = 18 * SECTOR_SIZE
KERNEL32_OFFSET = 26 * SECTOR_SIZE
KERNEL_SIZE = 8 * SECTOR_SIZE
BOOT_SIGNATURE = b"\x55\xAA"


def fail(message: str) -> None:
    raise SystemExit(f"image check failed: {message}")


def main() -> None:
    if len(sys.argv) != 6:
        fail(
            "usage: verify_image.py IMAGE BOOT_BIN STAGE2_BIN "
            "KERNEL64_BIN KERNEL32_BIN"
        )

    image_path, boot_path, stage2_path, kernel64_path, kernel32_path = map(
        Path, sys.argv[1:]
    )

    try:
        image = image_path.read_bytes()
        boot = boot_path.read_bytes()
        stage2 = stage2_path.read_bytes()
        kernel64 = kernel64_path.read_bytes()
        kernel32 = kernel32_path.read_bytes()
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
    if len(kernel64) != KERNEL_SIZE:
        fail(f"x86-64 kernel must be {KERNEL_SIZE} bytes, got {len(kernel64)}")
    if len(kernel32) != KERNEL_SIZE:
        fail(f"x86 kernel must be {KERNEL_SIZE} bytes, got {len(kernel32)}")

    if image[:SECTOR_SIZE] != boot:
        fail("boot sector in disk image does not match boot.bin")
    if image[STAGE2_OFFSET:STAGE2_OFFSET + STAGE2_SIZE] != stage2:
        fail("Stage 2 in sectors 2-17 does not match stage2.bin")
    if image[KERNEL64_OFFSET:KERNEL64_OFFSET + KERNEL_SIZE] != kernel64:
        fail("x86-64 kernel in sectors 19-26 does not match kernel64.bin")
    if image[KERNEL32_OFFSET:KERNEL32_OFFSET + KERNEL_SIZE] != kernel32:
        fail("x86 kernel in sectors 27-34 does not match kernel32.bin")

    print("Sprig image layout verified.")
    print("  image:       1.44 MiB")
    print("  boot sector: 512 bytes")
    print("  Stage 2:     8192 bytes at sectors 2-17")
    print("  x86-64:      4096 bytes at sectors 19-26")
    print("  x86:         4096 bytes at sectors 27-34")


if __name__ == "__main__":
    main()
