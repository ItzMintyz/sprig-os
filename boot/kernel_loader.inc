; ============================================================
; Sprig kernel selector and architecture handoff
; Stage 2 runs in 16-bit real mode.
;
; Disk layout:
;   Stage 2: sectors 2-17
;   x86-64 kernel: sectors 19-26, loaded at 0x10000
;   x86-32 kernel: sectors 27-34, loaded at 0x12000
;
; The kernel command prefers x86-64. If CPUID, PAE, or long mode
; is unavailable, it boots the 32-bit protected-mode kernel.
; ============================================================

s_kernel db 'kernel', 0

msg_kernel_load64:
    db 'CPU supports x86-64. Loading 64-bit kernel...', NL, 0
msg_kernel_load32:
    db 'Using 32-bit protected-mode kernel fallback.', NL, 0
msg_kernel_disk_error:
    db 'Kernel read failed. Check the boot image layout.', NL, 0
msg_kernel_no_cpuid:
    db 'CPUID unavailable; selecting 32-bit kernel.', NL, 0
msg_kernel_no_pae:
    db 'PAE unavailable; selecting 32-bit kernel.', NL, 0
msg_kernel_no_long_mode:
    db 'Long mode unavailable; selecting 32-bit kernel.', NL, 0

cmd_kernel:
    call check_long_mode
    jnc .load_kernel64

    ; SI contains the reason 64-bit mode is unavailable.
    call puts
    mov si, msg_kernel_load32
    call puts
    jmp .load_kernel32

.load_kernel64:
    mov si, msg_kernel_load64
    call puts

    ; Read sectors 19-26 to physical address 0x10000.
    ; CHS: cylinder 0, head 1, sector 1.
    mov dl, [boot_drive]
    mov ax, 0x1000
    mov es, ax
    xor bx, bx
    mov ah, 0x02
    mov al, 8
    mov ch, 0
    mov cl, 1
    mov dh, 1

    sti
    int 0x13
    cli
    jc .disk_error

    xor ax, ax
    mov ds, ax
    mov es, ax

    call enable_a20
    lgdt [gdt_descriptor]

    mov eax, cr0
    or eax, 0x00000001
    mov cr0, eax
    jmp 0x08:protected_entry64

.load_kernel32:
    ; Read sectors 27-34 to physical address 0x12000.
    ; CHS: cylinder 0, head 1, sector 9.
    mov dl, [boot_drive]
    mov ax, 0x1200
    mov es, ax
    xor bx, bx
    mov ah, 0x02
    mov al, 8
    mov ch, 0
    mov cl, 9
    mov dh, 1

    sti
    int 0x13
    cli
    jc .disk_error

    xor ax, ax
    mov ds, ax
    mov es, ax

    call enable_a20
    lgdt [gdt_descriptor]

    mov eax, cr0
    or eax, 0x00000001
    mov cr0, eax
    jmp 0x08:protected_entry32

.disk_error:
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov si, msg_kernel_disk_error
    jmp puts

enable_a20:
    in al, 0x92
    or al, 0x02
    and al, 0xFE
    out 0x92, al
    ret

; CF=0: use x86-64 kernel.
; CF=1: SI points to a reason to use 32-bit fallback.
check_long_mode:
    ; Test EFLAGS.ID to determine whether CPUID is available.
    pushfd
    pop eax
    mov ecx, eax
    xor eax, 0x00200000
    push eax
    popfd
    pushfd
    pop eax
    push ecx
    popfd
    xor eax, ecx
    test eax, 0x00200000
    jz .no_cpuid

    ; Check that basic CPUID leaf 1 is available.
    xor eax, eax
    cpuid
    cmp eax, 1
    jb .no_pae

    ; CPUID.01H:EDX[6] reports PAE support.
    mov eax, 1
    cpuid
    test edx, 0x00000040
    jz .no_pae

    ; Check that extended leaf 80000001H is available.
    mov eax, 0x80000000
    cpuid
    cmp eax, 0x80000001
    jb .no_long_mode

    ; CPUID.80000001H:EDX[29] reports long-mode support.
    mov eax, 0x80000001
    cpuid
    test edx, 0x20000000
    jz .no_long_mode

    clc
    ret

.no_cpuid:
    mov si, msg_kernel_no_cpuid
    stc
    ret

.no_pae:
    mov si, msg_kernel_no_pae
    stc
    ret

.no_long_mode:
    mov si, msg_kernel_no_long_mode
    stc
    ret

; GDT:
;   0x08 = 32-bit ring-0 code
;   0x10 = flat ring-0 data
;   0x18 = 64-bit ring-0 code
align 8
gdt_start:
    dq 0x0000000000000000
    dq 0x00CF9A000000FFFF
    dq 0x00CF92000000FFFF
    dq 0x00AF9A000000FFFF
gdt_end:

gdt_descriptor:
    dw gdt_end - gdt_start - 1
    dd gdt_start

bits 32

protected_entry32:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov fs, ax
    mov gs, ax
    mov esp, 0x0009F000

    ; Paging stays disabled in the compatibility kernel.
    mov eax, 0x00012000
    jmp eax

protected_entry64:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov fs, ax
    mov gs, ax
    mov esp, 0x00090000

    ; Enable PAE before loading the page-table root.
    mov eax, cr4
    or eax, 0x00000020
    mov cr4, eax

    ; PML4 at 0x1000 -> PDPT at 0x2000 -> PD at 0x3000.
    ; First PDE: 2 MiB identity mapping for physical 0-2 MiB.
    mov edi, 0x00001000
    xor eax, eax
    mov ecx, 3072
    rep stosd

    mov dword [0x00001000], 0x00002003
    mov dword [0x00002000], 0x00003003
    mov dword [0x00003000], 0x00000083

    mov eax, 0x00001000
    mov cr3, eax

    ; Set EFER.LME (IA32_EFER bit 8).
    mov ecx, 0xC0000080
    rdmsr
    or eax, 0x00000100
    wrmsr

    ; With PAE and LME set, paging activates IA-32e mode.
    mov eax, cr0
    or eax, 0x80000000
    mov cr0, eax

    jmp 0x18:long_mode_entry

bits 64

long_mode_entry:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov fs, ax
    mov gs, ax

    mov rsp, 0x0009F000
    xor rbp, rbp

    mov rax, 0x00010000
    jmp rax
