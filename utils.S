bits 64
default rel

global asm_strcat
global asm_strcatw
global convert_to_utf16
global convert_utf16_to_utf8
global clear_buffer
global get_chat_id_arg
global exit
extern MultiByteToWideChar
extern WideCharToMultiByte
extern ExitProcess
extern GetCommandLineW
extern CommandLineToArgvW
extern LocalFree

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
    mov r8b, [rdx]
    mov [rcx], r8b
    cmp r8b, 0               
    jz .fine                
    inc rcx                 
    inc rdx                 
    jmp .copia_loop

.fine:
    ret

; asm_strcatw(wchar_t* dest, wchar_t* src)
; Accetta: RCX = puntatore stringa destinazione, RDX = puntatore stringa sorgente
; Ritorna: RAX = puntatore alla stringa destinazione
asm_strcatw:
    mov rax, rcx                ; Salva l'inizio di dest per il valore di ritorno

.trova_fine_dest:
    cmp word [rcx], 0
    jz .copia_loop
    add rcx, 2                  ; Avanza di 1 word
    jmp .trova_fine_dest

.copia_loop:
    mov r8w, [rdx]              ; Legge 1 word nei 16 bit più bassi di r8
    mov [rcx], r8w              ; Prende la word appena letta e la scrive nel buffer di destinazione
    cmp r8w, 0                  ; Controlla se siamo arrivati a \0
    jz .fine                
    add rcx, 2                  ; Avanza di 1 word
    add rdx, 2                  ; Avanza di 1 word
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

; convert_utf16_to_utf8(wchar_t* src_utf16, char* dest_utf8, int max_dest_bytes)
; Riceve: RCX = src_utf16, RDX = dest_utf8, R8 = max_dest_bytes
convert_utf16_to_utf8:
    push rbp
    push r10
    push r11
    push r12
    mov rbp, rsp
    sub rsp, 80             ; Alloca spazio per gli 8 parametri

    ; Salviamo i parametri in ingresso prima di sovrascriverli
    mov r10, rcx
    mov r11, rdx
    mov r12, r8

    ; Configurazione dei parametri per WideCharToMultiByte
    mov rcx, 65001          ; 1
    xor rdx, rdx            ; 2
    mov r8, r10             ; 3
    mov r9, -1              ; 4

    mov [rsp + 32], r11     ; 5
    mov [rsp + 40], r12     ; 6
    mov qword [rsp + 48], 0 ; 7
    mov qword [rsp + 56], 0 ; 8

    call WideCharToMultiByte

    add rsp, 80
    pop r12
    pop r11
    pop r10
    pop rbp
    ret

; get_chat_id_arg(char* dest_ascii, const char* default_chat_id)
get_chat_id_arg:
    push rbp
    mov rbp, rsp
    
    push r12
    push r13
    push r14

    sub rsp, 72             

    mov r12, rcx            
    mov r13, rdx            

    call GetCommandLineW    
    
    mov rcx, rax            
    lea rdx, [rsp + 64]
    call CommandLineToArgvW 
    
    test rax, rax
    jz .ritorna_default

    mov r14, rax            
    mov ecx, [rsp + 64]     
    cmp ecx, 2              
    jl .libera_e_default

    mov rcx, 65001          
    xor rdx, rdx            
    mov r8, [r14 + 8]       
    mov r9d, -1             

    mov [rsp + 32], r12     
    mov dword [rsp + 40], 64
    mov qword [rsp + 48], 0 
    mov qword [rsp + 56], 0 
    call WideCharToMultiByte

    test rax, rax
    jz .libera_e_default    

    mov rcx, r14
    call LocalFree          

    mov rax, r12            
    jmp .fine

.libera_e_default:
    mov rcx, r14
    call LocalFree
.ritorna_default:
    mov rax, r13            

.fine:
    add rsp, 72
    pop r14
    pop r13
    pop r12
    pop rbp
    ret