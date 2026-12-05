; ============================================================
; Sprig OS — Stage 2 bootstrap environment
; Target: 16-bit x86 real mode
; Load address: 0000:8000
;
; Assemble:
;   nasm -f bin boot/stage2.asm -o build/stage2.bin
;
; Stage 1 loads exactly eight sectors (4096 bytes).
; ============================================================

bits 16
org 0x8000

%define NL                  13, 10
%define LINEBUF             0x9000
%define ARGPTR              0x9040
%define MAX_LINE_LENGTH     62

start:
    cli

    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7000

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
; ARGPTR points at the argument string, or at its NUL byte.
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
; String comparison
; Returns ZF=1 when the NUL-terminated strings match.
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
; Shell commands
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

    int 0x12                  ; AX = conventional base memory in KiB
    call print_dec

    mov si, msg_kb
    jmp puts

cmd_reboot:
    ; BIOS reset vector (physical address 0xFFFF0).
    jmp 0xFFFF:0x0000

cmd_halt:
    mov si, msg_halt
    call puts

.halt:
    cli
    hlt
    jmp .halt


; ------------------------------------------------------------
; BIOS text display helpers
; ------------------------------------------------------------

cls:
    mov ax, 0x0003            ; 80x25 color text mode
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
; Reads a line into ES:DI and appends a NUL terminator.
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
; Unsigned decimal output
; Input: AX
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


; ------------------------------------------------------------
; Command table
; Each entry is a string pointer followed by a near handler.
; ------------------------------------------------------------

cmdtable:
    dw s_help,     cmd_help
    dw s_clear,    cmd_clear
    dw s_ver,      cmd_ver
    dw s_echo,     cmd_echo
    dw s_mem,      cmd_mem
    dw s_reboot,   cmd_reboot
    dw s_halt,     cmd_halt
    dw 0, 0

s_help      db 'help', 0
s_clear     db 'clear', 0
s_ver       db 'ver', 0
s_echo      db 'echo', 0
s_mem       db 'mem', 0
s_reboot    db 'reboot', 0
s_halt      db 'halt', 0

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
    db '  help      Show this list', NL
    db '  clear     Clear the display', NL
    db '  ver       Show version information', NL
    db '  echo TXT  Print text', NL
    db '  mem       Show BIOS base-memory size', NL
    db '  reboot    Restart the machine', NL
    db '  halt      Stop the CPU', NL, 0

msg_version:
    db 'Sprig OS early bootstrap', NL
    db 'Boot mode: 16-bit BIOS real mode', NL
    db 'Target architecture: x86-64', NL, 0

msg_memory:
    db 'BIOS base memory: ', 0

msg_kb:
    db ' KiB', NL, 0

msg_halt:
    db 'Sprig halted.', NL, 0


; Keep the Stage 2 image exactly eight sectors.
times 4096 - ($ - $$) db 0
