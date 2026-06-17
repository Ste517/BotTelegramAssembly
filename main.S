bits 64
default rel

%include "config.inc"

global _start

extern clear_buffer
extern asm_strcat
extern asm_strcatw
extern convert_to_utf16
extern exit
extern init_http
extern close_http
extern make_request
extern GetStdHandle
extern ReadConsoleW
extern GetProcessHeap
extern HeapAlloc
extern HeapFree
extern UrlEscapeW

BUF_SIZE     equ 4096

section .rdata
    url_part1    db "/bot", 0
    url_part2    db "/sendMessage?chat_id=", 0
    text_param    db "&text=", 0

    bot_token    db TG_BOT_TOKEN, 0

    my_chat_id   db TG_CHAT_ID, 0

section .bss
    url_buffer_ascii  resb BUF_SIZE  
    url_buffer_utf16  resw BUF_SIZE
    read_buffer_utf16 resw BUF_SIZE
    std_handle        resq 1
    heap_handle       resq 1
section .text
_start:
    push rbp
    mov rbp, rsp
    sub rsp, 48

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

    mov rcx, -10                    ; Prendo l'handle per l'input da tastiera
    call GetStdHandle               
    mov [std_handle], rax           ; Metto l'handle nella variabile che ho definito in .bss
.get_input:
    mov rcx, [std_handle]
    lea rdx, [read_buffer_utf16]
    mov r8, BUF_SIZE-2
    lea r9, [rsp+40]
    mov qword [rsp+32], 0
    
    call ReadConsoleW
    
    mov rax, [rsp+40]

    cmp rax, 2                      ; Controllo quanti caratteri ha immesso l'utente, considerando anche \r\n finali
    jl .get_input                   ; Se questo numero è inferiore a 2 c'è stato un problema, richiedo l'input
    sub rax, 2                      ; Trovo il numero di caratteri effettivi (senza \r\n)
    shl rax, 1                      ; Moltiplico per 2 per trovare il numero di byte effettivi occupati da caratteri
    lea rsi, [read_buffer_utf16]    
    mov word [rsi + rax], 0         ; Trovo l'indirizzo del buffer in cui ho \r\n e li rimpiazzo con \0 (UTF-16)

    mov qword [rsp+40], BUF_SIZE*2

    lea rcx, [read_buffer_utf16]
    xor rdx, rdx
    lea r8, [rsp+40]                ; Immagazzino il numero di caratteri necessari ritornati come errore da UrlEscapeW
    mov r9d, 0
    call UrlEscapeW                 ; Faccio la prima chiamata, necessaria per sapere il numero di byte necessari per il buffer

    call GetProcessHeap             ; Metto da parte l'handle per l'heap
    mov [heap_handle], rax

    inc qword [rsp+40]
    mov rax, [rsp+40]               ; Prendo il numero di caratteri e lo moltiplico per 2 per ottenere i byte necessari in UTF-16
    shl rax, 1                      ; Bit-shifting -> 0000 0001 diventa 0000 0010 ossia viene moltiplicato per 2
    
    mov rcx, [heap_handle]
    mov rdx, 0x00000008             ; HEAP_ZERO_MEMORY
    mov r8, rax
    call HeapAlloc

    test rax, rax    
    jz .errore_heap

    mov r14, rax

    lea rcx, [read_buffer_utf16]    ; Carico il buffer che ho letto dall'utente
    mov rdx, r14                    ; Buffer di destinazione appena allocato sullo heap
    lea r8, [rsp+40]                ; Riprendo il valore usato prima per dire a UrlEscapeW quanti byte ha a disposizione
    mov r9d, 0
    call UrlEscapeW 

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
    lea rdx, [my_chat_id]
    call asm_strcat

    lea rcx, [url_buffer_ascii]
    lea rdx, [text_param]
    call asm_strcat
    
    lea rcx, [url_buffer_ascii]
    lea rdx, [url_buffer_utf16]
    mov r8, BUF_SIZE
    call convert_to_utf16

    ; Aggiungo il messaggio codificato

    lea rcx, [url_buffer_utf16]
    mov rdx, r14
    call asm_strcatw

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


.errore_heap:
    call close_http
    mov rcx, -1
    call exit
.tutto_ok:
    call close_http
    mov rcx, 0
    call exit
