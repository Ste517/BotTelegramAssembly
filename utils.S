bits 64
default rel

global asm_strcat
global convert_to_utf16
global clear_buffer
global exit
extern MultiByteToWideChar
extern ExitProcess

section .text

; asm_strcat(char* dest, const char* src)
; Accetta: RCX = puntatore stringa destinazione, RDX = puntatore stringa sorgente
; Ritorna: RAX = puntatore alla stringa destinazione
asm_strcat:
    mov rax, rcx

.trova_fine_dest:
    cmp byte [rcx], 0       ; Cerca il terminatore NULL in dest
    jz .copia_loop
    inc rcx
    jmp .trova_fine_dest

.copia_loop:
    mov al, [rdx]
    mov [rcx], al
    cmp al, 0               
    jz .fine                
    inc rcx                 
    inc rdx                 
    jmp .copia_loop

.fine:
    ret


; convert_to_utf16(const char* src_ascii, wchar_t* dest_utf16, int max_chars)
; Riceve: RCX = src_ascii, RDX = dest_utf16, R8 = max_chars
convert_to_utf16:
    push rbp
    mov rbp, rsp
    sub rsp, 48

    mov [rsp + 32], rdx     ; lpWideCharStr = dest_utf16
    mov [rsp + 40], r8      ; cchWideChar   = max_chars

    mov r8, rcx             ; lpMultiByteStr = src_ascii
    mov rcx, 65001          ; CodePage = CP_UTF8
    mov rdx, 0              ; dwFlags = 0
    mov r9, -1              ; cbMultiByte = -1 (rileva \0)

    call MultiByteToWideChar

    add rsp, 48
    pop rbp
    ret

; clear_buffer(int buffer_length, void* buffer_pointer)
; Accetta: RCX = lunghezza del buffer (in byte), RDX = puntatore a buffer
clear_buffer:
    test rcx, rcx
    jz .end
.clean_loop:
    mov byte [rdx], 0
    inc rdx
    dec rcx
    jnz .clean_loop
.end:
    ret

; exit(int status)
; Accetta: RCX = exit_code
exit:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    call ExitProcess
    add rsp, 32
    pop rbp
    ret
