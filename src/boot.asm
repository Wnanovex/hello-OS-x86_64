; -----------------------------------------------------------------------------
; Minimal Multiboot2 x86_64 bootstub (NASM)
; - 32-bit multiboot entry
; - Minimal Multiboot2 header
; - Validate multiboot magic
; - Setup identity-mapping for first 4 MiB using 2 MiB pages
; - Enable PAE, EFER.LME, and paging; far-jump to long mode 64-bit entry
; - Call external kernel_main (64-bit)
; -----------------------------------------------------------------------------

; ------------------------
; Constants
; ------------------------
%define MULTIBOOT_HEADER_MAGIC   0xe85250d6
%define MULTIBOOT_BOOTLOADER     0x36d76289

%define STACK_SIZE                16384          ; 16 KiB stack
%define PAGE_SIZE_4K              0x1000
%define PAGE_SIZE_2M              0x200000

%define PAGING_BASE               0x1000         ; place page tables at 0x1000.. (safe for example)
%define PML4_ADDR                 PAGING_BASE
%define PDP_ADDR                  (PAGING_BASE + 0x1000)
%define PD_ADDR                   (PAGING_BASE + 0x2000)

; Page flags
%define PF_PRESENT                0x1
%define PF_WRITABLE               0x2
%define PF_PS                     (1 << 7)       ; Page Size bit (for 2 MiB pages)
%define PF_DEFAULT                (PF_PRESENT | PF_WRITABLE)

; Control & MSR
%define CR4_PAE                   (1 << 5)
%define CR0_PG                    (1 << 31)
%define EFER_MSR                  0xC0000080
%define EFER_LME                  (1 << 8)

; VGA
%define VGA_BUFFER                0xB8000
%define VGA_ATTR_ERR              0x4F            ; bright white on red (attribute byte)
%define VGA_ATTR_OK               0x2F            ; bright white on green (example)

; ------------------------
; Multiboot header (minimal)
; ------------------------
section .multiboot_header
align 8
mb_header_start:
    dd MULTIBOOT_HEADER_MAGIC         ; magic
    dd 0                               ; architecture (0 = i386)
    dd mb_header_end - mb_header_start ; header_length
    dd -(MULTIBOOT_HEADER_MAGIC + 0 + (mb_header_end - mb_header_start)) ; checksum

    ; end tag (type=0, size=8)
    align 8
    dd 0
    dd 8
mb_header_end:

; ------------------------
; BSS / Stack
; ------------------------
section .bss
align 16
stack_bottom:
    resb STACK_SIZE
stack_top:

; ------------------------
; 32-bit entry code
; ------------------------
section .text
bits 32
global _start
_start:
    cli ; disables maskable hardware interrupts by clearing the interrupt flag (IF) in the EFLAGS/RFLAGS register.
    ; set stack (ESP should be linear address)
    mov esp, stack_top

    ; Validate multiboot bootloader magic (EAX from multiboot2)
    push ebx            ; preserve EBX (multiboot info ptr) if needed later
    call .check_multiboot

    ; setup minimal GDT and load it (we keep GDT descriptor in data section)
    lgdt [gdt_ptr_32]   ; loads 6-byte descriptor: dw limit; dd base

    ; Ensure we're CPL0 (multiboot normally loads kernel in protected mode)
    ; (we assume loader provided protected-mode + flat segments)

    ; Setup page tables (2 MiB pages) and enable long mode & paging
    call .setup_page_tables
    call .enable_long_mode_and_paging

    ; Far jump to 64-bit code selector (0x08) and label long_mode_entry
    ; Selector 0x08 corresponds to second GDT entry (index 1), which is our 64-bit code descriptor
    jmp 0x08:long_mode_entry

; ------------------------
; Validate multiboot magic
; ------------------------
.check_multiboot:
    cmp eax, MULTIBOOT_BOOTLOADER
    je .mb_ok
    ; error: show code 'M' (77)
    mov al, 'M'
    call .fatal_error
.mb_ok:
    ret

; ------------------------
; Setup page tables (build PML4, PDP, PD with two 2MiB pages)
; - We write 64-bit entries from 32-bit mode by writing low dword then high dword (zero)
; ------------------------
.setup_page_tables:
    ; clear page table memory region (we'll clear 3 pages: PML4, PDP, PD)
    mov edi, PAGING_BASE 
    mov ecx, 3 * (PAGE_SIZE_4K / 4)   ; number of dwords in 3 pages
    xor eax, eax
    rep stosd

    ;PML4[0] → PDP
    ;        PDP[0] → PD
    ;                     PD[0] → 0x000000 (page 1 2MiB)
    ;                     PD[1] → 0x200000 (page 2 2MiB)

    ; PML4[0] -> PDP
    ; low dword = PDP_ADDR | flags ; high dword = 0
    mov eax, PDP_ADDR
    or  eax, PF_DEFAULT
    mov [PML4_ADDR], eax
    mov dword [PML4_ADDR + 4], 0

    ; PDP[0] -> PD
    mov eax, PD_ADDR
    or  eax, PF_DEFAULT
    mov [PDP_ADDR], eax
    mov dword [PDP_ADDR + 4], 0

    ; PD: setup two entries mapping 0..4MiB using 2MiB pages with PS bit
    ; PD[0] -> phys 0x000000 (2MiB)
    ; PD[1] -> phys 0x00200000 (next 2MiB)
    mov ebx, 0                  ; page index
    mov edi, PD_ADDR            ; ED I points to PD entries memory
    mov ecx, 2                  ; we map two 2MiB pages = 4MiB
.map_pd_loop:
    ; calculate physical base = ebx * 2MiB
    mov eax, ebx
    shl eax, 21                 ; eax = ebx * 2^21 = ebx * 2MiB
    ; set flags: present | writable | PS
    or  eax, (PF_DEFAULT | PF_PS)
    ; write low dword then high dword = 0
    mov [edi], eax
    mov dword [edi + 4], 0
    add edi, 8                  ; next PD entry (8 bytes)
    inc ebx
    loop .map_pd_loop
    ret

; ------------------------
; Enable PAE, set EFER.LME, load CR3, enable paging
; ------------------------
.enable_long_mode_and_paging:
    ; Load CR3 with PML4 physical base (PML4_ADDR)
    mov eax, PML4_ADDR
    mov cr3, eax

    ; Enable PAE in CR4
    mov eax, cr4
    or  eax, CR4_PAE
    mov cr4, eax

    ; Enable LME (Long Mode Enable) in EFER MSR
    mov ecx, EFER_MSR
    rdmsr               ; returns edx:eax
    or  eax, EFER_LME
    ; edx remains unchanged (we use 0 high)
    wrmsr

    ; Finally, enable paging in CR0
    mov eax, cr0
    or  eax, CR0_PG
    mov cr0, eax

    ret

; ------------------------
; 32-bit fatal error: show a simple VGA message and halt
; entry: AL = error char (ASCII) ; EBX saved earlier
; ------------------------
.fatal_error:
    pushad
    mov edi, VGA_BUFFER

    mov al, 'E'  | (VGA_ATTR_ERR << 8)
    mov word [edi], ax
    add edi, 2
    mov al, 'R'
    mov word [edi], ax
    add edi, 2
    mov al, 'R'
    mov word [edi], ax
    add edi, 2
    mov al, ':'
    mov word [edi], ax
    add edi, 2
    mov al, ' '
    mov word [edi], ax
    add edi, 2

    ; Use passed AL directly
    mov ah, VGA_ATTR_ERR
    mov word [edi], ax

.halt_loop:
    cli
    hlt
    jmp .halt_loop

; ------------------------
; 64-bit entry (long mode)
; After far jump, CPU will be in long mode and CS = 0x08
; We must switch to 64-bit mode code (bits 64 directive)
; ------------------------
bits 64
long_mode_entry:
    ; Zero segment registers (not used in long mode)
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov fs, ax
    mov gs, ax

    ; Print "OK" message
    mov rdi, VGA_BUFFER
    mov al, 'O'
    mov ah, VGA_ATTR_OK        ; bright white on green
    mov word [rdi], ax
    add rdi, 2
    mov al, 'K'
    mov word [rdi], ax

    ; Call external kernel_main (64-bit symbol)
    extern kernel_main
    call kernel_main

    ; If kernel returns, halt
.halt:
    hlt
    jmp .halt

; ------------------------
; GDT (we provide minimal descriptors including a 64-bit code descriptor)
; The GDT layout (each descriptor 8 bytes):
;  [0] null
;  [1] 64-bit code segment (selector 0x08)
;  [2] 64-bit data segment (selector 0x10)  - not strictly used in long mode but set
; ------------------------
section .rodata
align 8
gdt_start:
    dq 0x0000000000000000         ; null descriptor

    ; 64-bit Code segment descriptor
    ; Many tutorials use 0x00af9a000000ffff - this compact form is common and works:
    ; (the descriptor sets L-bit (long) and present/writable/execute bits)
    dq 0x00af9a000000ffff

    ; Data segment descriptor (flat)
    dq 0x00af92000000ffff

gdt_end:

; 6-byte GDTR pointer for lgdt in 32-bit mode (dw limit; dd base)
gdt_ptr_32:
    dw gdt_end - gdt_start - 1
    dd gdt_start

; -----------------------------------------------------------------------------
; End of file
; -----------------------------------------------------------------------------
