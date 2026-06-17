bits 64
default rel

%include "config.inc"

global _start

extern clear_buffer
extern asm_strcat
extern asm_strcatw
extern convert_to_utf16
extern convert_utf16_to_utf8
extern exit
extern init_http
extern close_http
extern get_chat_id_arg
extern make_request
extern CreateFileW
extern GetFileSizeEx
extern ReadFile
extern CloseHandle
extern GetProcessHeap
extern HeapAlloc
extern HeapFree
extern UrlEscapeA

BUF_SIZE     equ 4096

section .rdata
    url_part1    db "/bot", 0
    url_part2    db "/sendMessage?parse_mode=MarkdownV2&chat_id=", 0
    msg_filename  db __utf16__(FILE_MESSAGGIO), 0, 0
    text_param    db "&text=", 0

    bot_token    db TG_BOT_TOKEN, 0

    my_chat_id   db TG_CHAT_ID, 0
section .bss
    url_buffer_ascii  resb BUF_SIZE  
    url_buffer_utf16  resw BUF_SIZE
    read_buffer_utf16 resw BUF_SIZE
    read_buffer_utf8  resb BUF_SIZE*3
    dynamic_chat_id   resb 64
    file_handle        resq 1
    heap_handle       resq 1
section .text
_start:
    push rbp
    mov rbp, rsp
    sub rsp, 64

    lea rcx, [dynamic_chat_id]
    lea rdx, [my_chat_id]
    call get_chat_id_arg
    mov r13, rax

    call init_http

    mov rcx, BUF_SIZE
    lea rdx, [url_buffer_ascii]
    call clear_buffer               ; Pulisco i buffer

    mov rcx, BUF_SIZE*2
    lea rdx, [url_buffer_utf16]
    call clear_buffer

    mov rcx, BUF_SIZE*2
    lea rdx, [read_buffer_utf16]
    call clear_buffer

    ; Inizio la lettura da file
    
    lea rcx, [msg_filename]
    mov rdx, 0x80000000
    mov r8, 1
    xor r9, r9
    mov qword [rsp+32], 3
    mov qword [rsp+40], 0x80
    mov qword [rsp+48], 0
    call CreateFileW

    cmp rax, -1
    jz .errore_apertura_file
    mov [file_handle], rax

    mov rcx, [file_handle]
    lea rdx, [rsp+40]               ; Cella dello stack dove salvare la dimensione
    call GetFileSizeEx
    
    mov r12, [rsp+40]               ; R12 = Dimensione esatta del file in BYTE
    test r12, r12
    jz .errore_file_vuoto           ; Se il file è vuoto (0 byte) saltiamo l'invio

    ; Limito la lettura a BUF_SIZE-2 per non sforare read_buffer_utf16
    cmp r12, (BUF_SIZE*2)-2
    jle .dim_ok
    mov r12, (BUF_SIZE*2)-2
.dim_ok:
    mov rcx, [file_handle]
    lea rdx, [read_buffer_utf16]    ; Destinazione
    mov r8, r12                     ; Quanti byte leggere
    lea r9, [rsp+40]                ; Quanti byte ha letto effettivamente
    mov qword [rsp+32], 0
    call ReadFile

    mov rcx, [file_handle]
    call CloseHandle

    lea rsi, [read_buffer_utf16]
    mov byte [rsi + r12], 0         ; Aggiungo \0\0 al buffer
    mov byte [rsi + r12 + 1], 0

    lea rcx, [read_buffer_utf16]    
    lea rdx, [read_buffer_utf8]     
    mov r8, BUF_SIZE * 3            
    call convert_utf16_to_utf8

    call GetProcessHeap             
    mov [heap_handle], rax

    mov rcx, rax
    mov rdx, 0x00000008             ; HEAP_ZERO_MEMORY
    mov r8, BUF_SIZE * 3
    call HeapAlloc
    test rax, rax    
    jz .errore_heap
    mov r14, rax

    mov qword [rsp+40], BUF_SIZE * 3

    lea rcx, [read_buffer_utf8]     ; Carico il buffer che ho letto dall'utente
    mov rdx, r14                    ; Buffer di destinazione appena allocato sullo heap
    lea r8, [rsp+40]
    mov r9d, 0
    call UrlEscapeA 

    ; Inizio a preparare l'url finale

    lea rcx, [url_buffer_ascii]
    lea rdx, [url_part1]
    call asm_strcat
    
    lea rcx, [url_buffer_ascii]
    lea rdx, [bot_token]
    call asm_strcat

    lea rcx, [url_buffer_ascii]
    lea rdx, [url_part2]
    call asm_strcat

    lea rcx, [url_buffer_ascii]
    mov rdx, r13
    call asm_strcat

    lea rcx, [url_buffer_ascii]
    lea rdx, [text_param]
    call asm_strcat
    
    lea rcx, [url_buffer_ascii]
    mov rdx, r14
    call asm_strcat

    lea rcx, [url_buffer_ascii]
    lea rdx, [url_buffer_utf16]
    mov r8, BUF_SIZE
    call convert_to_utf16

    xor rcx, rcx
    lea rdx, [url_buffer_utf16]
    call make_request               ; Invio il messaggio
    mov r12, rax

    mov rcx, [heap_handle]
    xor rdx, rdx
    mov r8, r14
    call HeapFree                   ; Libero la memoria allocata

    test r12, r12
    jz .tutto_ok
    
    call close_http
    mov rcx, r12
    call exit

.errore_file_vuoto:
    call close_http
    mov rcx, -3
    call exit
.errore_apertura_file:
    call close_http
    mov rcx, -2
    call exit
.errore_heap:
    call close_http
    mov rcx, -1
    call exit
.tutto_ok:
    call close_http
    mov rcx, 0
    call exit
