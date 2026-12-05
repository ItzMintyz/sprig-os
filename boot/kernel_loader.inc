; ============================================================
; Sprig Stage 2 -> x86-64 kernel handoff
;
; Included by boot/stage2.asm while still in 16-bit real mode.
; Disk layout: kernel occupies sectors 10-17 of the boot image.
; Load address: physical 0x00010000.
;
; Transition:
; BIOS read -> A20 -> protected mode -> PAE paging
; -> EFER.LME -> long mode -> kernel_entry
; ============================================================

s_kernel db 'kernel', 0

msg_kernel_load:
    db 'Loading Sprig x86-64 kernel...', NL, 0
msg_kernel_disk_error:
    db 'Kernel read failed. Check the boot image layout.', NL, 0
msg_kernel_no_cpuid:
    db 'Kernel unavailable: CPU does not support CPUID.', NL, 0
msg_kernel_no_pae:
    db 'Kernel unavailable: CPU does not support PAE.', NL, 0
msg_kernel_no_long_mode:
    db 'Kernel unavailable: CPU has no x86-64 long-mode support.', NL, 0


; ------------------------------------------------------------
; Shell command: load the kernel and transfer control to it.
; On a successful handoff this routine does not return.
; ------------------------------------------------------------

cmd_kernel:
    call check_long_mode
    jnc .load_kernel

    call puts
    ret

.load_kernel:
    mov si, msg_kernel_load
    call puts

    ; Read sectors 10-17 (eight sectors) to physical 0x10000.
    mov dl, [boot_drive]
    mov ax, 0x1000
    mov es, ax
    xor bx, bx
    mov ah, 0x02
    mov al, 8
    mov ch, 0
    mov cl, 10
    mov dh, 0

    sti
    int 0x13
    cli
    jc .disk_error

    ; Re-establish data segments after the BIOS call.
    xor ax, ax
    mov ds, ax
    mov es, ax

    ; Enable A20 through the fast A20 gate.
    in al, 0x92
    or al, 0x02
    and al, 0xFE
    out 0x92, al

    ; Install GDT and enter 32-bit protected mode.
    lgdt [gdt_descriptor]
    mov eax, cr0
    or eax, 0x00000001
    mov cr0, eax
    jmp 0x08:protected_entry

.disk_error:
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov si, msg_kernel_disk_error
    jmp puts


; ------------------------------------------------------------
; Check CPUID, PAE, and extended CPUID long-mode support.
; CF=0 means supported. CF=1 means SI points to an error.
; ------------------------------------------------------------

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

    ; Check that basic leaf 1 is available.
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


; ------------------------------------------------------------
; Global Descriptor Table
;   0x08 = 32-bit ring-0 code
;   0x10 = flat ring-0 data
;   0x18 = 64-bit ring-0 code
; ------------------------------------------------------------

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


; ============================================================
; 32-bit protected-mode setup
; ============================================================

bits 32

protected_entry:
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


; ============================================================
; 64-bit transition trampoline
; ============================================================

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

    ; The kernel image was loaded at physical address 0x10000.
    mov rax, 0x00010000
    jmp rax
