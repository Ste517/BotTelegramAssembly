bits 64
default rel

%include "config.inc"

global _start

extern clear_buffer
extern asm_strcat
extern convert_to_utf16
extern exit
extern init_http
extern close_http
extern make_request

BUF_SIZE     equ 1024

section .rdata
    url_part1    db "/bot", 0
    url_part2    db "/sendMessage?chat_id=", 0
    text_param    db "&text=Questo+messaggio+è+stato+scritto+in+Assembly!", 0

    bot_token    db TG_BOT_TOKEN, 0

    my_chat_id   db TG_CHAT_ID, 0

section .bss
    url_buffer_ascii resb BUF_SIZE  
    url_buffer_utf16 resw BUF_SIZE

section .text
_start:
    push rbp
    mov rbp, rsp
    sub rsp, 32

    call init_http

    mov rcx, BUF_SIZE
    lea rdx, [url_buffer_ascii]
    call clear_buffer

    mov rcx, BUF_SIZE*2
    lea rdx, [url_buffer_utf16]
    call clear_buffer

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


    xor rcx, rcx
    lea rdx, [url_buffer_utf16]
    call make_request

    test rax, rax
    jz .tutto_ok
    
    push rax
    call close_http
    pop rcx
    call exit

.tutto_ok:
    call close_http
    mov rcx, 0
    call exit
