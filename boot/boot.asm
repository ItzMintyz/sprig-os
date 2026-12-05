; ============================================================
; Sprig OS — Stage 1 BIOS bootloader
; Target: legacy x86 BIOS, 1.44 MiB floppy image
;
; Assemble:
;   nasm -f bin boot/boot.asm -o build/boot.bin
;
; The BIOS loads this sector at 0000:7C00. This boot sector
; loads sixteen sectors (8192 bytes) beginning at sector 2 to
; physical address 0000:8000, then transfers control there.
; ============================================================

bits 16
org 0x7C00

%define STAGE2_LOAD       0x8000
%define STAGE2_SECTORS    16

start:
    cli

    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    cld
    mov [boot_drive], dl

    ; BIOS disk read: cylinder 0, head 0, sectors 2–17.
    ; This fixed CHS layout is intentionally limited to the
    ; floppy image produced by the project Makefile.
    mov bx, STAGE2_LOAD
    mov ah, 0x02
    mov al, STAGE2_SECTORS
    mov ch, 0
    mov cl, 2
    mov dh, 0
    mov dl, [boot_drive]

    sti
    int 0x13
    cli
    jc disk_error

    ; Pass the original BIOS drive number to Stage 2 in DL.
    mov dl, [boot_drive]

    ; Stage 2 is loaded at physical 0x8000.
    jmp 0x0000:STAGE2_LOAD

disk_error:
    mov si, error_message

.print_error:
    lodsb
    test al, al
    jz .halt

    mov ah, 0x0E
    mov bx, 0x0007
    int 0x10
    jmp .print_error

.halt:
    cli
    hlt
    jmp .halt

boot_drive   db 0
error_message db 'SPRIG: unable to read Stage 2.', 0

; BIOS boot signature at offsets 510–511.
times 510 - ($ - $$) db 0
dw 0xAA55
