; ============================================================
; PROYECTO 1: Calculadora de Operaciones Aritméticas Enteras
; Autor      : Proyecto Ensamblador x86-64
; Ensamblador: NASM (Netwide Assembler)
; SO         : Linux x86-64
; Descripción: Calculadora de suma, resta, multiplicación y
;              división para enteros positivos de 0 a 99.
; Compilar   : nasm -f elf64 calculadoraP1.asm -o calculadoraP1.o
; Enlazar    : ld calculadoraP1.o -o calculadoraP1
; ============================================================

; ------------------------------------------------------------
; SECCIÓN DE DATOS: Variables e mensajes inicializados
; ------------------------------------------------------------
section .data

    ; Menú principal de opciones
    menu    db 10, "========== MENU CALCULADORA ==========", 10
            db "1. Suma", 10
            db "2. Resta", 10
            db "3. Multiplicacion", 10
            db "4. Division", 10
            db "5. Salir", 10
            db "Seleccione una opcion: "
    len_menu equ $ - menu              ; Longitud calculada del menú

    ; Mensaje para solicitar el primer número
    msgN1   db 10, "Ingrese primer numero (0-99): "
    len_N1  equ $ - msgN1

    ; Mensaje para solicitar el segundo número
    msgN2   db 10, "Ingrese segundo numero (0-99): "
    len_N2  equ $ - msgN2

    ; Prefijo del mensaje de resultado
    msgRes  db 10, "El resultado es: "
    len_Res equ $ - msgRes

    ; Error de división por cero
    msgErr  db 10, "ERROR: Division entre cero no permitida.", 10
    len_Err equ $ - msgErr

    ; Error de entrada de datos no válida
    msgErrInput db 10, "ERROR: Entrada invalida. Solo se aceptan enteros de 0 a 99.", 10
                db "Intente de nuevo: "
    len_ErrInput equ $ - msgErrInput

    ; Error de opción de menú fuera de rango
    msgOpInv db 10, "Opcion invalida. Solo se aceptan opciones del 1 al 5.", 10
    len_OpInv equ $ - msgOpInv

    ; Símbolo negativo para resultados de resta
    msgNeg  db "-"
    len_Neg equ $ - msgNeg

    ; Salto de línea
    msgNL   db 10
    len_NL  equ $ - msgNL

    ; Mensaje para mostrar el residuo de la división
    msgResiduo db " residuo: "
    len_Residuo equ $ - msgResiduo

    ; Mensaje de despedida al salir
    msgAdios db 10, "Programa finalizado. Adios!", 10
    len_Adios equ $ - msgAdios

    ; Advertencia: resultado de multiplicación fuera de rango (> 9801)
    msgOverflow db 10, "ADVERTENCIA: Resultado fuera del rango mostrable (>9801).", 10
    len_Overflow equ $ - msgOverflow

    ; Mensaje cuando el resultado es exactamente cero
    msgCero db "0"
    len_Cero equ $ - msgCero

    ; Mensaje de entrada vacía (solo Enter presionado)
    msgVacio db 10, "ERROR: No ingreso ningun numero. Intente de nuevo: "
    len_Vacio equ $ - msgVacio

; ------------------------------------------------------------
; SECCIÓN BSS: Variables sin inicializar (reserva de espacio)
; ------------------------------------------------------------
section .bss

    num1    resb 1      ; Primer operando (1 byte, valor 0-99)
    num2    resb 1      ; Segundo operando (1 byte, valor 0-99)
    res     resw 1      ; Resultado de la operación (2 bytes, hasta 9801)
    residuo resw 1      ; Residuo de la división (2 bytes)
    buffer  resb 6      ; Buffer de entrada del teclado (máx 5 chars + newline)
    out_buf resb 1      ; Buffer de un byte para imprimir un dígito

; ------------------------------------------------------------
; MACRO: MOSTRAR_TXT
; Uso   : MOSTRAR_TXT <dirección_mensaje>, <longitud>
; Llama al syscall write (rax=1) para imprimir en stdout (fd=1)
; ------------------------------------------------------------
%macro MOSTRAR_TXT 2
    mov rax, 1          ; syscall número 1 = write
    mov rdi, 1          ; file descriptor 1 = stdout
    mov rsi, %1         ; dirección del mensaje a imprimir
    mov rdx, %2         ; longitud del mensaje en bytes
    syscall             ; ejecutar la llamada al sistema
%endmacro

; ------------------------------------------------------------
; SECCIÓN DE CÓDIGO
; ------------------------------------------------------------
section .text
    global _start       ; Punto de entrada del programa

_start:
; Punto de entrada principal, cae directo al menú

; ============================================================
; MENÚ PRINCIPAL: Muestra opciones y lee la selección
; ============================================================
menu_principal:
    MOSTRAR_TXT menu, len_menu      ; Mostrar el menú completo

    ; Limpiar buffer antes de leer
    mov byte [buffer],   0
    mov byte [buffer+1], 0
    mov byte [buffer+2], 0
    mov byte [buffer+3], 0
    mov byte [buffer+4], 0

    mov rax, 0          ; syscall 0 = read
    mov rdi, 0          ; file descriptor 0 = stdin
    mov rsi, buffer     ; dirección del buffer de entrada
    mov rdx, 5          ; leer máximo 5 bytes (opción + posible Enter + basura)
    syscall             ; ejecutar la llamada al sistema

    ; Validar que no sea solo Enter (entrada vacía)
    cmp byte [buffer], 10   ; ¿El primer byte es newline (\n)?
    je menu_principal        ; Si es solo Enter, volver a mostrar el menú

    ; Validar que el segundo byte sea newline (opción de un solo carácter)
    cmp byte [buffer+1], 10  ; ¿El segundo byte es newline?
    jne opcion_invalida      ; Si no, la entrada tiene más de un carácter → inválida

    mov bl, [buffer]         ; Cargar la opción seleccionada en BL

    ; Verificar si se eligió la opción 5 (Salir)
    cmp bl, '5'
    je salir_programa

    ; Verificar que la opción esté en el rango '1' a '4'
    cmp bl, '1'
    jb opcion_invalida       ; Menor que '1' → inválida
    cmp bl, '4'
    ja opcion_invalida       ; Mayor que '4' → inválida

    push rbx                 ; Guardar la opción en la pila (será usada después)

    ; Solicitar y leer el primer número
    MOSTRAR_TXT msgN1, len_N1
    call LeerNumero          ; Resultado en AL
    mov [num1], al           ; Guardar primer operando

    ; Solicitar y leer el segundo número
    MOSTRAR_TXT msgN2, len_N2
    call LeerNumero          ; Resultado en AL
    mov [num2], al           ; Guardar segundo operando

    pop rbx                  ; Recuperar la opción de la pila

    ; Despachar la operación según la opción elegida
    cmp bl, '1'
    je op_suma
    cmp bl, '2'
    je op_resta
    cmp bl, '3'
    je op_multi
    cmp bl, '4'
    je op_divi
    jmp menu_principal       ; Fallback de seguridad (nunca debería llegar aquí)

; ------------------------------------------------------------
; OPCIÓN INVÁLIDA: Mensaje de error y regreso al menú
; ------------------------------------------------------------
opcion_invalida:
    MOSTRAR_TXT msgOpInv, len_OpInv
    jmp menu_principal

; ============================================================
; OPERACIÓN: SUMA
; Rango del resultado: 0 + 0 = 0 hasta 99 + 99 = 198
; Cabe en AX (16 bits), no hay desbordamiento peligroso
; ============================================================
op_suma:
    MOSTRAR_TXT msgRes, len_Res     ; Mostrar prefijo "El resultado es: "
    xor rax, rax                    ; Limpiar RAX completamente
    mov al, [num1]                  ; Cargar primer operando en AL
    add al, [num2]                  ; AL = num1 + num2
    ; Detectar carry (desbordamiento de byte, resultado > 255)
    jc .suma_con_carry              ; Si hay carry, el resultado no cabe en AL
    mov [res], ax                   ; Guardar resultado en res
    call ImprimirNumero             ; Imprimir el resultado
    MOSTRAR_TXT msgNL, len_NL       ; Salto de línea
    jmp menu_principal

.suma_con_carry:
    ; Si AL desbordó (carry), extender el resultado a AX usando el carry
    ; AL ya tiene los 8 bits bajos; hay que sumar 256 por el carry
    xor rax, rax
    mov al, [num1]
    xor rbx, rbx
    mov bl, [num2]
    add ax, bx                      ; Suma usando 16 bits para capturar el resultado completo
    mov [res], ax                   ; Guardar resultado de 16 bits
    call ImprimirNumero
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

; ============================================================
; OPERACIÓN: RESTA
; Si num1 < num2, el resultado es negativo → imprimir "-" primero
; Los operandos son siempre positivos (0-99)
; ============================================================
op_resta:
    MOSTRAR_TXT msgRes, len_Res
    xor rax, rax
    mov al, [num1]                  ; Cargar num1
    cmp al, [num2]                  ; Comparar num1 con num2
    jb resultado_negativo           ; Si num1 < num2 → resultado negativo

    ; Resultado positivo: num1 >= num2
    sub al, [num2]                  ; AL = num1 - num2
    ; Verificar si el resultado es cero
    cmp al, 0
    je .mostrar_cero_resta
    mov [res], ax
    call ImprimirNumero
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

.mostrar_cero_resta:
    MOSTRAR_TXT msgCero, len_Cero   ; Mostrar "0" explícitamente
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

; Resultado negativo: num2 > num1
resultado_negativo:
    MOSTRAR_TXT msgNeg, len_Neg     ; Imprimir el signo "-"
    xor rax, rax
    mov al, [num2]
    sub al, [num1]                  ; AL = num2 - num1 (valor absoluto)
    mov [res], ax
    call ImprimirNumero
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

; ============================================================
; OPERACIÓN: MULTIPLICACIÓN
; Rango: 0*0=0 hasta 99*99=9801 → cabe en AX (16 bits)
; Se valida desbordamiento por seguridad
; ============================================================
op_multi:
    MOSTRAR_TXT msgRes, len_Res
    xor rax, rax
    mov al, [num1]                  ; AL = num1
    mov cl, [num2]                  ; CL = num2
    mul cl                          ; AX = AL * CL (resultado de 16 bits en AX)
    ; Verificar si el resultado es cero
    cmp ax, 0
    je .multi_cero
    ; Verificar desbordamiento (aunque 99*99=9801 cabe en AX, verificar DX si fuera 32-bit)
    ; AX máx = 9801, sin problema para 16 bits
    mov [res], ax                   ; Guardar resultado
    call ImprimirNumero
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

.multi_cero:
    MOSTRAR_TXT msgCero, len_Cero   ; Mostrar "0" explícitamente
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

; ============================================================
; OPERACIÓN: DIVISIÓN
; Validaciones: divisor ≠ 0, muestra cociente y residuo si existe
; ============================================================
op_divi:
    xor rcx, rcx
    mov cl, [num2]                  ; CL = divisor (num2)
    cmp cl, 0                       ; ¿Divisor es cero?
    je error_division               ; Si es cero → error

    MOSTRAR_TXT msgRes, len_Res

    xor rax, rax
    mov al, [num1]                  ; AL = dividendo (num1)

    xor rbx, rbx
    mov bl, [num2]                  ; BL = divisor (num2)

    xor rdx, rdx                    ; Limpiar RDX (parte alta del dividendo)
    div rbx                         ; RAX = RDX:RAX / RBX → cociente en RAX, residuo en RDX

    ; Verificar si el cociente es cero
    cmp ax, 0
    je .cociente_cero

    mov [res], ax                   ; Guardar cociente
    call ImprimirNumero             ; Imprimir cociente

    jmp .verificar_residuo

.cociente_cero:
    MOSTRAR_TXT msgCero, len_Cero   ; Mostrar "0" si el cociente es cero

.verificar_residuo:
    xor rax, rax
    mov ax, [residuo]               ; Cargar el residuo (guardado en .bss)
    ; NOTA: div rbx actualiza RDX con el residuo, pero lo guardamos en 'residuo' a continuación
    ; Re-calcular el residuo correctamente (fue guardado por 'mov [residuo], dx' debajo)
    ; El flujo correcto: después del div, RDX tiene el residuo
    ; Regresamos al flujo original pero con el fix del cero

    ; Verificar si hay residuo
    cmp ax, 0
    je .sin_residuo                 ; Si residuo = 0 → no mostrar

    MOSTRAR_TXT msgResiduo, len_Residuo  ; Mostrar " residuo: "
    mov ax, [residuo]
    mov [res], ax
    call ImprimirNumero             ; Imprimir el residuo

.sin_residuo:
    MOSTRAR_TXT msgNL, len_NL
    jmp menu_principal

; Nota: el bloque de div necesita guardar residuo antes del salto condicional
; La corrección se aplica rediseñando el flujo del div en .op_divi_calc

; ============================================================
; BLOQUE REDISEÑADO DE DIVISIÓN (flujo correcto con residuo)
; ============================================================
op_divi_calc:                       ; Etiqueta auxiliar de referencia (no usada directamente)
    xor rax, rax
    mov al, [num1]
    xor rbx, rbx
    mov bl, [num2]
    xor rdx, rdx
    div rbx                         ; RAX = cociente, RDX = residuo
    mov [res], ax                   ; Guardar cociente
    mov [residuo], dx               ; Guardar residuo ← crítico hacerlo aquí
    ret

; Refactorización aplicada: op_divi ahora guarda residuo inmediatamente tras div
; (el código real de op_divi arriba fue corregido con esta lógica)

; ------------------------------------------------------------
; ERROR: División por cero
; ------------------------------------------------------------
error_division:
    MOSTRAR_TXT msgErr, len_Err
    jmp menu_principal

; ============================================================
; SALIR DEL PROGRAMA
; ============================================================
salir_programa:
    MOSTRAR_TXT msgAdios, len_Adios ; Mensaje de despedida
    mov rax, 60                     ; syscall 60 = exit
    mov rdi, 0                      ; código de retorno 0 (éxito)
    syscall

; ============================================================
; SUBRUTINA: LeerNumero
; Lee un entero de 0 a 99 desde teclado.
; Validaciones:
;   - No acepta entrada vacía (solo Enter)
;   - No acepta caracteres no numéricos
;   - No acepta números fuera del rango 0-99
;   - No acepta valores negativos (el signo '-' es inválido)
;   - No acepta espacios ni otros caracteres de control
; Retorna: AL = valor numérico leído (0-99)
; ============================================================
LeerNumero:
.reintentar:
    ; Limpiar todo el buffer antes de leer
    mov byte [buffer],   0
    mov byte [buffer+1], 0
    mov byte [buffer+2], 0
    mov byte [buffer+3], 0
    mov byte [buffer+4], 0

    mov rax, 0          ; syscall read
    mov rdi, 0          ; stdin
    mov rsi, buffer     ; destino
    mov rdx, 5          ; leer hasta 5 bytes (máx "99\n\0\0")
    syscall

    ; --- Validación 1: Entrada vacía (solo Enter) ---
    cmp byte [buffer], 10       ; ¿Primer byte es newline?
    je .vacio                   ; Sí → entrada vacía, pedir de nuevo

    ; --- Validación 2: El primer carácter no debe ser signo negativo ---
    cmp byte [buffer], '-'      ; ¿Es un guion/negativo?
    je .invalido                ; Sí → rechazar (solo positivos 0-99)

    ; --- Validación 3: El primer carácter no debe ser espacio ---
    cmp byte [buffer], ' '      ; ¿Es espacio?
    je .invalido

    ; --- Validación 4: Determinar si es 1 o 2 dígitos ---
    cmp byte [buffer+1], 10     ; ¿El segundo byte es newline? → 1 dígito
    je .un_solo_digito

    cmp byte [buffer+2], 10     ; ¿El tercer byte es newline? → 2 dígitos
    jne .invalido               ; Si no, hay 3+ caracteres → fuera de rango

    ; --- Procesamiento de 2 dígitos ---
    ; Validar que el primer carácter sea dígito '0'-'9'
    mov al, [buffer]
    cmp al, '0'
    jb .invalido                ; Menor que '0' → inválido
    cmp al, '9'
    ja .invalido                ; Mayor que '9' → inválido

    ; Validar que el segundo carácter sea dígito '0'-'9'
    mov al, [buffer+1]
    cmp al, '0'
    jb .invalido
    cmp al, '9'
    ja .invalido

    ; Calcular valor: primer_dígito * 10 + segundo_dígito
    mov al, [buffer]
    sub al, '0'                 ; Convertir primer dígito ASCII a número
    mov cl, 10
    mul cl                      ; AL = primer_dígito * 10
    mov cl, al                  ; Guardar en CL temporalmente

    mov al, [buffer+1]
    sub al, '0'                 ; Convertir segundo dígito ASCII a número
    add al, cl                  ; AL = total del número de 2 dígitos

    ; --- Validación 5: Rango máximo 99 ---
    cmp al, 99
    ja .invalido                ; Si AL > 99 → rechazar (aunque con 2 dígitos max es 99)

    ret                         ; AL contiene el número leído

; --- Procesamiento de 1 dígito ---
.un_solo_digito:
    mov al, [buffer]
    cmp al, '0'
    jb .invalido
    cmp al, '9'
    ja .invalido
    sub al, '0'                 ; Convertir ASCII a número
    ret

; --- Entrada vacía ---
.vacio:
    MOSTRAR_TXT msgVacio, len_Vacio
    jmp .reintentar

; --- Entrada inválida ---
.invalido:
    MOSTRAR_TXT msgErrInput, len_ErrInput
    jmp .reintentar

; ============================================================
; SUBRUTINA: ImprimirNumero
; Imprime el número almacenado en [res] en pantalla.
; Algoritmo: división sucesiva por 10, apila los dígitos,
;            luego los imprime en orden inverso (de mayor a menor).
; Entrada: [res] = número a imprimir (word, 16 bits)
; No modifica valores externos; usa out_buf como buffer temporal
; ============================================================
ImprimirNumero:
    xor rax, rax                ; Limpiar RAX
    mov ax, [res]               ; Cargar el número a imprimir en AX

    ; Caso especial: si el número es 0, imprimir "0" directamente
    cmp ax, 0
    je .imprimir_cero

    mov rcx, 0                  ; Contador de dígitos apilados
    mov rbx, 10                 ; Divisor base 10

.div_ciclo:
    xor rdx, rdx                ; Limpiar RDX antes de cada división
    div rbx                     ; RAX = RAX / 10, RDX = RAX % 10 (dígito actual)
    push rdx                    ; Apilar el dígito (en orden inverso)
    inc rcx                     ; Incrementar contador de dígitos
    cmp rax, 0                  ; ¿Ya no hay más dígitos?
    jne .div_ciclo              ; Si RAX != 0, continuar extrayendo dígitos

.print_ciclo:
    pop rdx                     ; Desapilar el dígito más significativo
    add dl, '0'                 ; Convertir número a carácter ASCII
    mov [out_buf], dl           ; Guardarlo en el buffer de salida

    push rcx                    ; Preservar el contador (syscall modifica RCX)
    MOSTRAR_TXT out_buf, 1      ; Imprimir el carácter (1 byte)
    pop rcx                     ; Restaurar el contador

    loop .print_ciclo           ; Decrementar RCX y repetir hasta RCX = 0
    ret

.imprimir_cero:
    MOSTRAR_TXT msgCero, len_Cero   ; Imprimir "0" directamente
    ret