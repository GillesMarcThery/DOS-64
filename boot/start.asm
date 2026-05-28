; =========================================================
; DOS-64 - Boot minimal Multiboot2
; Compatible avec GRUB
; Architecture : x86 32 bits
; =========================================================

; ---------------------------------------------------------
; SECTION MULTIBOOT2
; ---------------------------------------------------------
; Cette section contient l'en-tête spécial que GRUB cherche
; lorsqu'il charge un kernel.
; Sans cet en-tête, GRUB refusera de démarrer l'OS.
; ---------------------------------------------------------

section .multiboot

; Alignement sur 8 octets obligatoire pour Multiboot2
align 8

header_start:

    ; -----------------------------------------------------
    ; Signature magique Multiboot2
    ; Permet à GRUB d'identifier le fichier comme bootable
    ; -----------------------------------------------------
    dd 0xE85250D6

    ; -----------------------------------------------------
    ; Architecture cible
    ; 0 = architecture x86 classique
    ; -----------------------------------------------------
    dd 0

    ; -----------------------------------------------------
    ; Taille totale de l'en-tête Multiboot
    ; -----------------------------------------------------
    dd header_end - header_start

    ; -----------------------------------------------------
    ; Checksum
    ; La somme des 4 premiers champs doit être égale à 0
    ; -----------------------------------------------------
    dd -(0xE85250D6 + 0 + (header_end - header_start))

    ; -----------------------------------------------------
    ; Tag de fin Multiboot2
    ; Type = 0
    ; Flags = 0
    ; Taille = 8 octets
    ; -----------------------------------------------------
    dw 0
    dw 0
    dd 8

header_end:


; ---------------------------------------------------------
; SECTION BSS
; ---------------------------------------------------------
; Cette section contient les variables non initialisées.
; Ici on réserve simplement de la mémoire pour la pile.
; ---------------------------------------------------------

section .bss

; Alignement mémoire propre sur 16 octets
align 16

; Bas de la pile
stack_bottom:

    ; -----------------------------------------------------
    ; Réserve 16 Ko pour la pile
    ; resb = reserve bytes
    ; -----------------------------------------------------
    resb 16384

; Haut de la pile
; La pile x86 grandit vers le bas
stack_top:


; ---------------------------------------------------------
; SECTION CODE
; ---------------------------------------------------------
; Contient le code exécutable du kernel
; ---------------------------------------------------------

section .text

; Génération de code 32 bits
; GRUB démarre le kernel en mode protégé 32 bits
bits 32

; ---------------------------------------------------------
; Rend le symbole _start visible au linker
; C'est le point d'entrée du kernel
; ---------------------------------------------------------
global _start

; ---------------------------------------------------------
; Fonction C définie dans kernel.c
; ---------------------------------------------------------
extern kernel_main


; =========================================================
; POINT D'ENTRÉE DU KERNEL
; =========================================================

_start:

    ; -----------------------------------------------------
    ; Initialisation du registre ESP
    ; ESP = pointeur de pile x86
    ; -----------------------------------------------------
    mov esp, stack_top

    ; -----------------------------------------------------
    ; Appel de la fonction principale du kernel en C
    ; -----------------------------------------------------
    call kernel_main


; =========================================================
; BOUCLE INFINIE
; =========================================================
; Si jamais kernel_main retourne, on bloque ici.
; =========================================================

.hang:

    ; -----------------------------------------------------
    ; Désactive les interruptions matérielles
    ; -----------------------------------------------------
    cli

    ; -----------------------------------------------------
    ; Halt CPU
    ; Met le processeur en pause jusqu'à interruption
    ; -----------------------------------------------------
    hlt

    ; -----------------------------------------------------
    ; Boucle infinie
    ; -----------------------------------------------------
    jmp .hang