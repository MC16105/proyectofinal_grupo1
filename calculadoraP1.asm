section .data
    ; Mensajes de la interfaz
    menu    db 10, "========== MENU CALCULADORA ==========", 10
            db "1. Suma", 10
            db "2. Resta", 10
            db "3. Multiplicacion", 10
            db "4. Division", 10
            db "5. Salir", 10
            db "Seleccione una opcion: "
    len_menu equ $ - menu
            
    msgN1   db 10, "Ingrese primer numero (00-99): "
    len_N1  equ $ - msgN1
    
    msgN2   db 10, "Ingrese segundo numero (00-99): "
    len_N2  equ $ - msgN2
    
    msgRes  db 10, "El resultado es: "
    len_Res equ $ - msgRes
    
    msgErr  db 10, "ERROR: Division entre cero no permitida.", 10
    len_Err equ $ - msgErr
    
    msgNeg  db "-"
    len_Neg equ $ - msgNeg
    
    msgAdios db 10, "Programa finalizado. ¡Adios!", 10
    len_Adios equ $ - msgAdios

section .bss
    num1    resb 1
    num2    resb 1
    res     resw 1
    buffer  resb 5   
    out_buf resb 1


; MACROS FUNCIONALES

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
    
    ; Leer opción elegida
    mov rax, 0          
    mov rdi, 0          
    mov rsi, buffer
    mov rdx, 2          
    syscall
    
    mov bl, [buffer]    
    
    cmp bl, '5'
    je salir_programa
    
    cmp bl, '1'
    jb menu_principal
    cmp bl, '4'
    ja menu_principal
    
    push rbx

    ; Solicitar primer número
    MOSTRAR_TXT msgN1, len_N1
    call LeerNumero
    mov [num1], al
    
    ; Solicitar segundo número
    MOSTRAR_TXT msgN2, len_N2
    call LeerNumero
    mov [num2], al

    pop rbx

    ; Transferencia de control
    cmp bl, '1'
    je op_suma
    cmp bl, '2'
    je op_resta
    cmp bl, '3'
    je op_multi
    cmp bl, '4'
    je op_divi
    jmp menu_principal

op_suma:
    MOSTRAR_TXT msgRes, len_Res
    xor rax, rax
    mov al, [num1]
    add al, [num2]
    mov [res], ax
    call ImprimirNumero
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
    jmp menu_principal

resultado_negativo:
    MOSTRAR_TXT msgNeg, len_Neg
    mov al, [num2]
    sub al, [num1]
    mov [res], ax
    call ImprimirNumero
    jmp menu_principal

op_multi:
    MOSTRAR_TXT msgRes, len_Res
    xor rax, rax
    mov al, [num1]
    mov cl, [num2]
    mul cl              
    mov [res], ax
    call ImprimirNumero
    jmp menu_principal

op_divi:
    ; VALIDACIÓN: Evitar división entre cero
    xor rcx, rcx        ; Limpiar RCX completo
    mov cl, [num2]      ; Cargar el divisor en CL
    cmp cl, 0           ; ¿Es cero?
    je error_division
    
    MOSTRAR_TXT msgRes, len_Res
    
    ; --- AQUÍ ESTÁ EL CAMBIO MAESTRO DE 64 BITS ---
    xor rax, rax        
    mov al, [num1]      ; RAX = Dividendo limpio (ej: 21)
    
    xor rbx, rbx        
    mov bl, [num2]      ; RBX = Divisor limpio (ej: 3)
    
    xor rdx, rdx        ; ¡Obligatorio! Limpiar RDX antes de una división de 64 bits
    
    div rbx             ; Realiza RAX / RBX -> El COCIENTE exacto se guarda en RAX
    
    ; Guardar el resultado directamente desde RAX a la memoria
    mov [res], ax       ; Guardamos los 16 bits del cociente limpio
    
    call ImprimirNumero
    jmp menu_principal

error_division:
    MOSTRAR_TXT msgErr, len_Err
    jmp menu_principal

salir_programa:
    MOSTRAR_TXT msgAdios, len_Adios
    mov rax, 60         
    mov rdi, 0          
    syscall

; SUBRUTINAS DE CONTROL DE ENTRADA Y SALIDA

LeerNumero:
    ; Limpiar buffer de entrada para evitar saltos de línea residuales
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
    je LeerNumero       ; Si se presionó un enter fantasma, reintenta

    cmp byte [buffer+1], 10  ; Verifica si es de un solo dígito
    je .un_solo_digito

    ; CASO: 2 dígitos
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
    sub al, '0'         
    ret

ImprimirNumero:
    xor rax, rax
    mov ax, [res]       ; Cargar el resultado limpio de 16 bits
    mov rcx, 0          ; Contador de dígitos
    mov rbx, 10         ; Divisor base decimal

.div_ciclo:
    xor rdx, rdx        ; Limpiar RDX completo antes de dividir en 64 bits
    div rbx             ; RDX:RAX / RBX -> RAX (Cociente), RDX (Residuo)
    push rdx            ; Guardar residuo en la pila
    inc rcx
    cmp rax, 0
    jne .div_ciclo

.print_ciclo:
    pop rdx             ; Recuperar residuo limpio
    add dl, '0'         
    mov [out_buf], dl
    
    push rcx            ; Respaldar contador de bucle
    MOSTRAR_TXT out_buf, 1
    pop rcx             ; Restaurar contador
    
    loop .print_ciclo
    ret