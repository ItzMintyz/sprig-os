NASM ?= nasm
QEMU ?= qemu-system-x86_64
XORRISO ?= xorriso
PYTHON ?= python3

BUILD_DIR := build
BOOT_BIN := $(BUILD_DIR)/boot.bin
STAGE2_BIN := $(BUILD_DIR)/stage2.bin
KERNEL64_BIN := $(BUILD_DIR)/kernel64.bin
KERNEL32_BIN := $(BUILD_DIR)/kernel32.bin
IMAGE := $(BUILD_DIR)/sprig.img
ISO_ROOT := $(BUILD_DIR)/iso
ISO := $(BUILD_DIR)/sprig.iso

.PHONY: all image check iso run run-32 clean

all: image

image: $(IMAGE)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(BOOT_BIN): boot/boot.asm | $(BUILD_DIR)
	$(NASM) -f bin $< -o $@
	test "$$(wc -c < $@)" -eq 512

$(STAGE2_BIN): boot/stage2.asm boot/kernel_loader.inc | $(BUILD_DIR)
	$(NASM) -f bin $< -o $@
	test "$$(wc -c < $@)" -eq 8192

$(KERNEL64_BIN): kernel/entry.asm | $(BUILD_DIR)
	$(NASM) -f bin $< -o $@
	test "$$(wc -c < $@)" -eq 4096

$(KERNEL32_BIN): kernel/entry32.asm | $(BUILD_DIR)
	$(NASM) -f bin $< -o $@
	test "$$(wc -c < $@)" -eq 4096

$(IMAGE): $(BOOT_BIN) $(STAGE2_BIN) $(KERNEL64_BIN) $(KERNEL32_BIN)
	dd if=/dev/zero of=$@ bs=512 count=2880 status=none
	dd if=$(BOOT_BIN) of=$@ conv=notrunc status=none
	dd if=$(STAGE2_BIN) of=$@ bs=512 seek=1 conv=notrunc status=none
	dd if=$(KERNEL64_BIN) of=$@ bs=512 seek=18 conv=notrunc status=none
	dd if=$(KERNEL32_BIN) of=$@ bs=512 seek=26 conv=notrunc status=none

check: $(IMAGE)
	$(PYTHON) tools/verify_image.py $(IMAGE) $(BOOT_BIN) $(STAGE2_BIN) $(KERNEL64_BIN) $(KERNEL32_BIN)

iso: $(IMAGE)
	rm -rf $(ISO_ROOT)
	mkdir -p $(ISO_ROOT)/boot
	cp $(IMAGE) $(ISO_ROOT)/boot/sprig.img
	$(XORRISO) -as mkisofs -R -J -V SPRIG \
		-c boot/boot.cat -b boot/sprig.img \
		-o $(ISO) $(ISO_ROOT)
	$(XORRISO) -indev $(ISO) -report_el_torito plain

run: $(IMAGE)
	$(QEMU) -m 16M -drive file=$(IMAGE),format=raw,if=floppy -boot a

# Emulate an older 486-class CPU without CPUID or PAE.
# The kernel command should select the 32-bit fallback.
run-32: $(IMAGE)
	$(QEMU) -cpu 486 -m 16M -drive file=$(IMAGE),format=raw,if=floppy -boot a

clean:
	rm -rf $(BUILD_DIR)
