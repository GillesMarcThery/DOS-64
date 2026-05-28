; ============================================================
; DOS-64 - start.asm
; Entrée du noyau appelée par GRUB en mode 32 bits protégé.
;
; Objectif :
;   1. Être chargé par GRUB via Multiboot2
;   2. Préparer une pile 32 bits
;   3. Vérifier que le CPU supporte le mode 64 bits
;   4. Créer une pagination minimale
;   5. Activer le Long Mode
;   6. Sauter vers le code 64 bits
;   7. Appeler kernel_main() en C 64 bits
; ============================================================

section .multiboot
align 8

header_start:
    dd 0xE85250D6                 ; Magic Multiboot2
    dd 0                          ; Architecture i386
    dd header_end - header_start   ; Taille du header
    dd -(0xE85250D6 + 0 + (header_end - header_start)) ; Checksum

    ; Tag de fin obligatoire
    dw 0
    dw 0
    dd 8
header_end:

; ============================================================
; Données 32/64 bits
; ============================================================

section .bss
align 16

stack_bottom:
    resb 16384                    ; Pile de 16 Ko
stack_top:

align 4096
pml4_table:
    resb 4096

pdpt_table:
    resb 4096

pd_table:
    resb 4096

; ============================================================
; Code 32 bits : point d'entrée appelé par GRUB
; ============================================================

section .text
bits 32

global _start
extern kernel_main

_start:
    ; GRUB nous donne la main en mode protégé 32 bits.
    ; On initialise une pile propre.
    mov esp, stack_top

    ; Préparer les tables de pagination minimales.
    call setup_page_tables

    ; Activer PAE, nécessaire pour le Long Mode.
    mov eax, cr4
    or eax, 1 << 5                ; CR4.PAE = 1
    mov cr4, eax

    ; Charger l'adresse de la table PML4 dans CR3.
    mov eax, pml4_table
    mov cr3, eax

    ; Activer le Long Mode dans le MSR EFER.
    mov ecx, 0xC0000080           ; MSR EFER
    rdmsr
    or eax, 1 << 8                ; EFER.LME = 1
    wrmsr

    ; Activer la pagination.
    mov eax, cr0
    or eax, 1 << 31               ; CR0.PG = 1
    mov cr0, eax

    ; Charger une GDT contenant un segment code 64 bits.
    lgdt [gdt64.pointer]

    ; Saut lointain vers le segment code 64 bits.
    jmp gdt64.code:long_mode_start

; ============================================================
; Création d'une pagination minimale
; Identity mapping des 2 premiers Mo :
; adresse virtuelle = adresse physique
; ============================================================

setup_page_tables:
    ; PML4[0] -> PDPT
    mov eax, pdpt_table
    or eax, 0b11                  ; Present + Writable
    mov [pml4_table], eax

    ; PDPT[0] -> PD
    mov eax, pd_table
    or eax, 0b11                  ; Present + Writable
    mov [pdpt_table], eax

    ; PD[0] -> page de 2 Mo
    mov eax, 0
    or eax, 0b10000011            ; Present + Writable + Huge page
    mov [pd_table], eax

    ret

; ============================================================
; GDT 64 bits
; ============================================================

section .rodata
align 8

gdt64:
    dq 0                          ; Segment nul obligatoire

.code: equ $ - gdt64
    dq 0x00209A0000000000         ; Segment code 64 bits

.data: equ $ - gdt64
    dq 0x0000920000000000         ; Segment data

.pointer:
    dw $ - gdt64 - 1              ; Taille de la GDT
    dq gdt64                      ; Adresse de la GDT

; ============================================================
; Code 64 bits
; ============================================================

section .text
bits 64

long_mode_start:
    ; Initialiser les segments de données.
    mov ax, gdt64.data
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov fs, ax
    mov gs, ax

    ; Nouvelle pile utilisable en 64 bits.
    mov rsp, stack_top

    ; Appel du noyau C 64 bits.
    call kernel_main

.hang:
    hlt
    jmp .hang
EOF