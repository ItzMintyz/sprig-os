NASM ?= nasm
QEMU ?= qemu-system-x86_64
PYTHON ?= python3

BUILD_DIR := build
BOOT_BIN := $(BUILD_DIR)/boot.bin
STAGE2_BIN := $(BUILD_DIR)/stage2.bin
IMAGE := $(BUILD_DIR)/sprig.img

.PHONY: all image check run clean

all: image

image: $(IMAGE)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

$(BOOT_BIN): boot/boot.asm | $(BUILD_DIR)
	$(NASM) -f bin $< -o $@
	test "$$(wc -c < $@)" -eq 512

$(STAGE2_BIN): boot/stage2.asm | $(BUILD_DIR)
	$(NASM) -f bin $< -o $@
	test "$$(wc -c < $@)" -eq 4096

$(IMAGE): $(BOOT_BIN) $(STAGE2_BIN)
	dd if=/dev/zero of=$@ bs=512 count=2880 status=none
	dd if=$(BOOT_BIN) of=$@ conv=notrunc status=none
	dd if=$(STAGE2_BIN) of=$@ bs=512 seek=1 conv=notrunc status=none

check: $(IMAGE)
	$(PYTHON) tools/verify_image.py $(IMAGE) $(BOOT_BIN) $(STAGE2_BIN)

run: $(IMAGE)
	$(QEMU) -m 16M -drive file=$(IMAGE),format=raw,if=floppy -boot a

clean:
	rm -rf $(BUILD_DIR)
