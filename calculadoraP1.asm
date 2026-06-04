section .data
    menu    db 10, "========== MENU CALCULADORA ==========", 10
            db "1. Suma", 10
            db "2. Resta", 10
            db "3. Multiplicacion", 10
            db "4. Division", 10
            db "5. Salir", 10
            db "Seleccione una opcion: "
    len_menu equ $ - menu

    msgN1   db 10, "Ingrese primer numero (0-99): "
    len_N1  equ $ - msgN1

    msgN2   db 10, "Ingrese segundo numero (0-99): "
    len_N2  equ $ - msgN2

    msgRes  db 10, "El resultado es: "
    len_Res equ $ - msgRes

    msgErr  db 10, "ERROR: Division entre cero no permitida.", 10
    len_Err equ $ - msgErr

    msgErrInput db 10, "ERROR: Entrada invalida. Intente de nuevo: "
    len_ErrInput equ $ - msgErrInput

    msgOpInv db 10, "Opcion invalida. Intente de nuevo.", 10
    len_OpInv equ $ - msgOpInv

    msgNeg  db "-"
    len_Neg equ $ - msgNeg

    msgNL   db 10
    len_NL  equ $ - msgNL

    msgResiduo db " residuo: "
    len_Residuo equ $ - msgResiduo

    msgAdios db 10, "Programa finalizado. Adios!", 10
    len_Adios equ $ - msgAdios

section .bss
    num1    resb 1
    num2    resb 1
    res     resw 1
    residuo resw 1
    buffer  resb 5
    out_buf resb 1

%macro MOSTRAR_TXT 2
    mov rax, 1
    mov rdi, 1
    mov rsi, %1
    mov rdx, %2
    syscall
%endmacro

section .text
    global _start

_start:

menu_principal:
    MOSTRAR_TXT menu, len_menu

    mov rax, 0
    mov rdi, 0
    mov rsi, buffer
    mov rdx, 4
    syscall

    mov bl, [buffer]

    cmp bl, '5'
    je salir_programa

    cmp bl, '1'
    jb opcion_invalida
    cmp bl, '4'
    ja opcion_invalida

    push rbx

    MOSTRAR_TXT msgN1, len_N1
    call LeerNumero
    mov [num1], al

    MOSTRAR_TXT msgN2, len_N2
    call LeerNumero
    mov [num2], al

    pop rbx

    cmp bl, '1'
    je op_suma
    cmp bl, '2'
    je op_resta
    cmp bl, '3'
    je op_multi
    cmp bl, '4'
    je op_divi
    jmp menu_principal

opcion_invalida:
    MOSTRAR_TXT msgOpInv, len_OpInv
    jmp menu_principal

op_suma:
    MOSTRAR_TXT msgRes, len_Res
    xor rax, rax
    mov al, [num1]
    add al, [num2]
    mov [res], ax
    call ImprimirNumero
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

op_resta:
    MOSTRAR_TXT msgRes, len_Res
    xor rax, rax
    mov al, [num1]
    cmp al, [num2]
    jb resultado_negativo

    sub al, [num2]
    mov [res], ax
    call ImprimirNumero
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

resultado_negativo:
    MOSTRAR_TXT msgNeg, len_Neg
    mov al, [num2]
    sub al, [num1]
    mov [res], ax
    call ImprimirNumero
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

op_multi:
    MOSTRAR_TXT msgRes, len_Res
    xor rax, rax
    mov al, [num1]
    mov cl, [num2]
    mul cl
    mov [res], ax
    call ImprimirNumero
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

op_divi:
    xor rcx, rcx
    mov cl, [num2]
    cmp cl, 0
    je error_division

    MOSTRAR_TXT msgRes, len_Res

    xor rax, rax
    mov al, [num1]

    xor rbx, rbx
    mov bl, [num2]

    xor rdx, rdx
    div rbx

    mov [res], ax
    mov [residuo], dx

    call ImprimirNumero

    xor rax, rax
    mov ax, [residuo]
    cmp ax, 0
    je .sin_residuo

    MOSTRAR_TXT msgResiduo, len_Residuo
    mov ax, [residuo]
    mov [res], ax
    call ImprimirNumero

.sin_residuo:
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

error_division:
    MOSTRAR_TXT msgErr, len_Err
    jmp menu_principal

salir_programa:
    MOSTRAR_TXT msgAdios, len_Adios
    mov rax, 60
    mov rdi, 0
    syscall

LeerNumero:
.reintentar:
    mov byte [buffer], 0
    mov byte [buffer+1], 0
    mov byte [buffer+2], 0
    mov byte [buffer+3], 0

    mov rax, 0
    mov rdi, 0
    mov rsi, buffer
    mov rdx, 4
    syscall

    cmp byte [buffer], 10
    je .reintentar

    cmp byte [buffer+1], 10
    je .un_solo_digito

    cmp byte [buffer+2], 10
    jne .invalido

    mov al, [buffer]
    cmp al, '0'
    jb .invalido
    cmp al, '9'
    ja .invalido

    mov al, [buffer+1]
    cmp al, '0'
    jb .invalido
    cmp al, '9'
    ja .invalido

    mov al, [buffer]
    sub al, '0'
    mov cl, 10
    mul cl
    mov cl, al

    mov al, [buffer+1]
    sub al, '0'
    add al, cl
    ret

.un_solo_digito:
    mov al, [buffer]
    cmp al, '0'
    jb .invalido
    cmp al, '9'
    ja .invalido

    sub al, '0'
    ret

.invalido:
    MOSTRAR_TXT msgErrInput, len_ErrInput
    jmp .reintentar

ImprimirNumero:
    xor rax, rax
    mov ax, [res]
    mov rcx, 0
    mov rbx, 10

.div_ciclo:
    xor rdx, rdx
    div rbx
    push rdx
    inc rcx
    cmp rax, 0
    jne .div_ciclo

.print_ciclo:
    pop rdx
    add dl, '0'
    mov [out_buf], dl

    push rcx
    MOSTRAR_TXT out_buf, 1
    pop rcx

    loop .print_ciclo
    ret