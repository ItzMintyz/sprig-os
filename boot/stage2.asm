; ============================================================
; Sprig OS — Stage 2 bootstrap environment
; Target: 16-bit x86 real mode
; Load address: 0000:8000
;
; This is a bootstrap shell, not the final kernel command set.
; It deliberately uses BIOS services until Sprig owns its drivers.
; ============================================================

bits 16
org 0x8000

%define NL                  13, 10
%define LINEBUF             0xA000
%define ARGPTR              0xA040
%define CPU_VENDOR          0xA060
%define MAX_LINE_LENGTH     62

start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7000
    mov [boot_drive], dl      ; drive number passed by Stage 1
    cld
    sti

    call cls
    mov si, msg_banner
    call puts

.prompt:
    mov si, msg_prompt
    call puts
    mov di, LINEBUF
    call gets
    cmp byte [LINEBUF], 0
    je .prompt
    call dispatch
    jmp .prompt


; ------------------------------------------------------------
; Command dispatcher
; Splits "command arguments" at the first space.
; ------------------------------------------------------------

dispatch:
    mov si, LINEBUF

.scan:
    mov al, [si]
    test al, al
    jz .store_args
    cmp al, ' '
    je .split
    inc si
    jmp .scan

.split:
    mov byte [si], 0
    inc si

.skip_spaces:
    cmp byte [si], ' '
    jne .store_args
    inc si
    jmp .skip_spaces

.store_args:
    mov [ARGPTR], si
    mov bx, cmdtable

.next_command:
    mov di, [bx]
    test di, di
    jz .unknown
    mov si, LINEBUF
    call strcmp
    je .execute
    add bx, 4
    jmp .next_command

.execute:
    call word [bx + 2]
    ret

.unknown:
    mov si, msg_unknown
    jmp puts


; ------------------------------------------------------------
; String comparison: ZF=1 when strings match.
; ------------------------------------------------------------

strcmp:
    push si
    push di

.compare:
    mov al, [si]
    cmp al, [di]
    jne .done
    test al, al
    jz .done
    inc si
    inc di
    jmp .compare

.done:
    pop di
    pop si
    ret


; ------------------------------------------------------------
; Shell commands available in the bootstrap.
; ------------------------------------------------------------

cmd_help:
    mov si, msg_help
    jmp puts

cmd_clear:
    jmp cls

cmd_ver:
    mov si, msg_version
    jmp puts

cmd_echo:
    mov si, [ARGPTR]
    call puts
    call newline
    ret

cmd_mem:
    mov si, msg_memory
    call puts
    int 0x12                  ; AX = conventional memory in KiB
    call print_dec
    mov si, msg_kb
    jmp puts

cmd_time:
    mov si, msg_time
    call puts
    mov al, 0x04              ; RTC hours, packed BCD on standard PC RTCs
    call cmos
    call print_bcd
    mov al, ':'
    call putc
    mov al, 0x02              ; minutes
    call cmos
    call print_bcd
    mov al, ':'
    call putc
    mov al, 0x00              ; seconds
    call cmos
    call print_bcd
    jmp newline

cmd_date:
    mov si, msg_date
    call puts
    mov al, 0x32              ; century
    call cmos
    call print_bcd
    mov al, 0x09              ; year
    call cmos
    call print_bcd
    mov al, '-'
    call putc
    mov al, 0x08              ; month
    call cmos
    call print_bcd
    mov al, '-'
    call putc
    mov al, 0x07              ; day
    call cmos
    call print_bcd
    jmp newline

cmd_cpu:
    ; CPUID availability is checked through EFLAGS.ID before use.
    pushfd
    pop eax
    mov ebx, eax
    xor eax, 0x00200000
    push eax
    popfd
    pushfd
    pop eax
    xor eax, ebx
    test eax, 0x00200000
    jz .no_cpuid

    ; Restore the original EFLAGS before querying the processor.
    push ebx
    popfd

    xor eax, eax
    cpuid
    mov [CPU_VENDOR], ebx
    mov [CPU_VENDOR + 4], edx
    mov [CPU_VENDOR + 8], ecx
    mov byte [CPU_VENDOR + 12], 0

    mov si, msg_cpu
    call puts
    mov si, CPU_VENDOR
    call puts
    jmp newline

.no_cpuid:
    push ebx
    popfd
    mov si, msg_no_cpuid
    jmp puts

cmd_disk:
    mov si, msg_disk
    call puts

    mov al, [boot_drive]
    call print_hex8
    call newline

    ; Probe BIOS disk parameters for the boot device.
    mov dl, [boot_drive]
    mov ah, 0x08
    int 0x13
    jc .unavailable

    mov si, msg_disk_ok
    jmp puts

.unavailable:
    mov si, msg_disk_error
    jmp puts

cmd_install:
    mov si, msg_install
    jmp puts

cmd_reboot:
    ; BIOS reset vector.
    jmp 0xFFFF:0x0000

cmd_halt:
    mov si, msg_halt
    call puts

.halt:
    cli
    hlt
    jmp .halt


; ------------------------------------------------------------
; BIOS text output
; ------------------------------------------------------------

cls:
    mov ax, 0x0003
    int 0x10
    ret

putc:
    push bx
    mov ah, 0x0E
    mov bx, 0x0007
    int 0x10
    pop bx
    ret

newline:
    mov al, 13
    call putc
    mov al, 10
    jmp putc

puts:
    lodsb
    test al, al
    jz .done
    call putc
    jmp puts

.done:
    ret


; ------------------------------------------------------------
; BIOS keyboard input
; ------------------------------------------------------------

gets:
    xor cx, cx

.read_key:
    xor ah, ah
    int 0x16

    cmp al, 13
    je .enter
    cmp al, 8
    je .backspace
    cmp al, 32
    jb .read_key

    cmp cx, MAX_LINE_LENGTH
    jae .read_key

    stosb
    inc cx
    call putc
    jmp .read_key

.backspace:
    test cx, cx
    jz .read_key
    dec di
    dec cx

    mov al, 8
    call putc
    mov al, ' '
    call putc
    mov al, 8
    call putc
    jmp .read_key

.enter:
    xor al, al
    stosb
    call newline
    ret


; ------------------------------------------------------------
; Numeric formatting
; ------------------------------------------------------------

print_dec:
    xor cx, cx
    mov bx, 10

.divide:
    xor dx, dx
    div bx
    push dx
    inc cx
    test ax, ax
    jnz .divide

.output:
    pop ax
    add al, '0'
    call putc
    loop .output
    ret

print_bcd:
    push ax
    shr al, 4
    add al, '0'
    call putc
    pop ax
    and al, 0x0F
    add al, '0'
    jmp putc

print_hex8:
    push ax
    shr al, 4
    call print_hex_nibble
    pop ax

    push ax
    and al, 0x0F
    call print_hex_nibble
    pop ax
    ret

print_hex_nibble:
    cmp al, 9
    jbe .digit
    add al, 'A' - 10
    jmp putc

.digit:
    add al, '0'
    jmp putc

cmos:
    out 0x70, al
    in al, 0x71
    ret


; ------------------------------------------------------------
; Command table: string pointer followed by near handler.
; ------------------------------------------------------------

cmdtable:
    dw s_help,     cmd_help
    dw s_clear,    cmd_clear
    dw s_ver,      cmd_ver
    dw s_echo,     cmd_echo
    dw s_mem,      cmd_mem
    dw s_time,     cmd_time
    dw s_date,     cmd_date
    dw s_cpu,      cmd_cpu
    dw s_disk,     cmd_disk
    dw s_install,  cmd_install
    dw s_kernel,   cmd_kernel
    dw s_reboot,   cmd_reboot
    dw s_halt,     cmd_halt
    dw 0, 0

s_help      db 'help', 0
s_clear     db 'clear', 0
s_ver       db 'ver', 0
s_echo      db 'echo', 0
s_mem       db 'mem', 0
s_time      db 'time', 0
s_date      db 'date', 0
s_cpu       db 'cpu', 0
s_disk      db 'disk', 0
s_install   db 'install', 0
s_reboot    db 'reboot', 0
s_halt      db 'halt', 0

boot_drive  db 0

msg_banner:
    db 'Sprig Operating System', NL
    db 'Independent OS bootstrap', NL
    db 'x86-64 target / 16-bit BIOS startup', NL
    db 'Type help for available commands.', NL, NL, 0

msg_prompt:
    db 'sprig> ', 0

msg_unknown:
    db 'Unknown command. Type help.', NL, 0

msg_help:
    db 'Sprig bootstrap commands:', NL
    db '  help       Show commands', NL
    db '  clear      Clear display', NL
    db '  ver        Version information', NL
    db '  echo TXT   Print text', NL
    db '  mem        Conventional memory size', NL
    db '  time/date  Read the real-time clock', NL
    db '  cpu        Read CPU vendor via CPUID', NL
    db '  disk       Probe the BIOS boot device', NL
    db '  install    Installation status', NL
    db '  kernel     Enter the native x86-64 kernel', NL
    db '  reboot     Restart the computer', NL
    db '  halt       Halt the processor', NL, NL
    db 'Filesystem, networking and package commands', NL
    db 'will arrive with their kernel subsystems.', NL, 0

msg_version:
    db 'Sprig OS early bootstrap', NL
    db 'Boot mode: 16-bit BIOS real mode', NL
    db 'Target architecture: x86-64', NL
    db 'Build: 0.2 kernel handoff', NL, 0

msg_memory:
    db 'Conventional memory: ', 0

msg_kb:
    db ' KiB', NL, 0

msg_time:
    db 'RTC time: ', 0

msg_date:
    db 'RTC date (century-year): ', 0

msg_cpu:
    db 'CPU vendor: ', 0

msg_no_cpuid:
    db 'CPUID is unavailable on this processor.', NL, 0

msg_disk:
    db 'BIOS boot drive: 0x', 0

msg_disk_ok:
    db 'BIOS disk services responded.', NL, 0

msg_disk_error:
    db 'BIOS could not query this drive.', NL, 0

msg_install:
    db 'Installer is not available yet.', NL
    db 'This build boots from ISO media only.', NL
    db 'No disk has been changed.', NL, 0

msg_halt:
    db 'Sprig halted.', NL, 0


%include "boot/kernel_loader.inc"

; Stage 1 loads exactly sixteen sectors (8192 bytes).
times 8192 - ($ - $$) db 0
