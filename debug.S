bits 64
default rel

global stampa_buffer

extern GetStdHandle
extern WriteConsoleW

section .text

; stampa_buffer(wchar_t* buffer)
; Accetta: RCX = puntatore alla stringa UTF-16 terminata da null (\0\0)
stampa_buffer:
    push rbp
    mov rbp, rsp
    sub rsp, 64                     

    mov [rsp + 48], rcx

    xor r8, r8                      ; R8 conterrà il numero di caratteri
    mov rax, rcx
.strlen_loop:
    cmp word [rax], 0               ; Cerco \0\0
    jz .strlen_done
    inc r8                          ; Incrementa il contatore caratteri
    add rax, 2                      ; Avanza di 1 word
    jmp .strlen_loop
.strlen_done:

    test r8, r8
    jz .fine

    mov r10, r8                     

    mov rcx, -11
    call GetStdHandle

    mov rcx, rax
    mov rdx, [rsp + 48]
    mov r8, r10
    lea r9, [rsp + 40]
    mov qword [rsp + 32], 0

    call WriteConsoleW

.fine:
    add rsp, 64
    pop rbp
    ret