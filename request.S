bits 64
default rel

global make_request
global init_http
global close_http

extern WinHttpOpen
extern WinHttpConnect
extern WinHttpCloseHandle
extern WinHttpOpenRequest
extern WinHttpSendRequest
extern WinHttpReceiveResponse
extern exit

section .rdata
    
    tg_host         db __utf16__("api.telegram.org"), 0, 0
    ua_name         db __utf16__("AsmTelegramBot"), 0, 0

    get_req_text    db __utf16__("GET"), 0, 0
    post_req_text   db __utf16__("POST"), 0, 0

    metodo_switch_table dq case_get, case_post

section .bss
    http_handle         resq 1
    http_conn_handle    resq 1

section .text
init_http:
    push rbp
    mov rbp, rsp
    sub rsp, 48
    
    lea rcx, [ua_name]
    xor rdx, rdx
    xor r8, r8
    xor r9, r9
    mov qword [rsp+32], rdx

    call WinHttpOpen
    test rax, rax
    jz .errore

    mov [http_handle], rax

    mov rcx, rax
    lea rdx, [tg_host]
    mov r8, 443
    xor r9, r9

    call WinHttpConnect
    test rax,rax
    jz .errore_conn

    mov [http_conn_handle], rax

    add rsp, 48
    pop rbp
    ret

.errore_conn:
    mov rcx, [http_handle]
    call WinHttpCloseHandle
    mov rcx, 20
    call exit
.errore:
    mov rcx, 10
    call exit

; make_request(int metodo_enum, void* path_utf16)
; Accetta: RCX = metodo da usare (GET = 0, POST = 1), RDX = puntatore a stringa path
make_request:
    push r12
    push rbp
    mov rbp, rsp
    sub rsp, 56

    cmp rcx, 1
    ja mr_errore

    mov r8, rdx

    lea rax, [rel metodo_switch_table]
    jmp [rax + rcx * 8]

case_get:
    lea rdx, [get_req_text]
    jmp mr_prosegui

case_post:
    lea rdx, [post_req_text]
    jmp mr_prosegui

mr_prosegui:
    mov rcx, [http_conn_handle]
    xor r9, r9
    mov qword [rsp + 32], r9
    mov qword [rsp + 40], r9
    mov dword [rsp + 48], 0x00800000

    call WinHttpOpenRequest
    test rax, rax
    jz mr_errore_open_req
    mov r12, rax

    mov rcx, r12
    xor rdx, rdx
    xor r8, r8
    xor r9, r9
    mov dword [rsp + 32], edx
    mov dword [rsp + 40], edx
    mov qword [rsp + 48], rdx
    call WinHttpSendRequest
    test rax, rax
    jz mr_errore_send_req

    mov rcx, r12
    xor rdx, rdx
    call WinHttpReceiveResponse
    test rax, rax
    jz mr_errore_recv_resp

    mov rcx, r12
    call WinHttpCloseHandle
    xor rax, rax

    jmp mr_fine_make_request

mr_errore_recv_resp:
    mov rcx, r12
    call WinHttpCloseHandle
    mov rax, 33
    jmp mr_fine_make_request

mr_errore_send_req:
    mov rcx, r12
    call WinHttpCloseHandle
    mov rax, 32
    jmp mr_fine_make_request

mr_errore_open_req:
    mov rax, 31
    jmp mr_fine_make_request

mr_errore:
    mov rax, 30

mr_fine_make_request:
    add rsp, 56
    pop rbp
    pop r12
    ret


close_http:
    push rbp
    mov rbp, rsp
    sub rsp, 32

    mov rcx, [rel http_conn_handle]
    test rcx, rcx
    jz .skip_conn
    call WinHttpCloseHandle
.skip_conn:

    mov rcx, [rel http_handle]
    test rcx, rcx
    jz .end_close_http
    call WinHttpCloseHandle

.end_close_http:
    add rsp, 32
    pop rbp
    ret