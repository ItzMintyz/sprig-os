; ============================================================
; Sprig native kernel entry
; Target: x86-64 long mode
; Load address: physical 0x00010000
; ============================================================

bits 64
org 0x00010000

kernel_entry:
    cli
    cld

    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov fs, ax
    mov gs, ax

    mov rsp, 0x0009F000
    xor rbp, rbp

    ; Clear the 80x25 VGA text buffer.
    mov rdi, 0x000B8000
    mov rcx, 80 * 25
    mov ax, 0x0720
    rep stosw

    mov rdi, 0x000B8000
    mov rsi, msg_title
    mov ah, 0x0A
    call puts

    mov rdi, 0x000B80A0
    mov rsi, msg_arch
    mov ah, 0x07
    call puts

    mov rdi, 0x000B8140
    mov rsi, msg_paging
    mov ah, 0x07
    call puts

    mov rdi, 0x000B81E0
    mov rsi, msg_status
    mov ah, 0x07
    call puts

    mov rdi, 0x000B8280
    mov rsi, msg_next
    mov ah, 0x0E
    call puts

.halt:
    hlt
    jmp .halt


; RSI = zero-terminated string
; RDI = VGA text cell address
; AH  = text attribute
puts:
    lodsb
    test al, al
    jz .done

    mov word [rdi], ax
    add rdi, 2
    jmp puts

.done:
    ret


msg_title  db 'SPRIG KERNEL ONLINE', 0
msg_arch   db 'Execution mode: x86-64 long mode', 0
msg_paging db 'Paging: first 2 MiB identity-mapped', 0
msg_status db 'Kernel is running without BIOS services.', 0
msg_next   db 'Next: IDT, exceptions, physical memory manager.', 0

; Stage 2 loads exactly eight sectors (4096 bytes).
times 4096 - ($ - $$) db 0
