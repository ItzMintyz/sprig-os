; ============================================================
; Sprig compatibility kernel
; Target: 32-bit x86 protected mode
; Load address: physical 0x00012000
; ============================================================

bits 32
org 0x00012000

kernel32_entry:
    cli
    cld

    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov fs, ax
    mov gs, ax

    mov esp, 0x0009F000
    xor ebp, ebp

    ; Clear the 80x25 VGA text buffer.
    mov edi, 0x000B8000
    mov ecx, 80 * 25
    mov ax, 0x0720
    rep stosw

    mov edi, 0x000B8000
    mov esi, msg_title
    mov bl, 0x0A
    call puts

    mov edi, 0x000B80A0
    mov esi, msg_arch
    mov bl, 0x07
    call puts

    mov edi, 0x000B8140
    mov esi, msg_paging
    mov bl, 0x07
    call puts

    mov edi, 0x000B81E0
    mov esi, msg_status
    mov bl, 0x07
    call puts

    mov edi, 0x000B8280
    mov esi, msg_next
    mov bl, 0x0E
    call puts

.halt:
    hlt
    jmp .halt

; ESI = zero-terminated string
; EDI = VGA text cell address
; BL  = text attribute
puts:
    lodsb
    test al, al
    jz .done

    mov [edi], al
    mov [edi + 1], bl
    add edi, 2
    jmp puts

.done:
    ret

msg_title  db 'SPRIG KERNEL ONLINE', 0
msg_arch   db 'Execution mode: 32-bit protected mode', 0
msg_paging db 'Paging: disabled (compatibility kernel)', 0
msg_status db 'Kernel is running without BIOS services.', 0
msg_next   db 'PAE not required. 64-bit mode needs a capable CPU.', 0

times 4096 - ($ - $$) db 0
