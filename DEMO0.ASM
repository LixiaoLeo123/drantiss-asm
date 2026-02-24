assume cs:code, ds:code, ss:code

code segment
                org 0                           ;start from 07e0:0000
                jmp main_logic

        str0    db '1) reset pc', 0ah, 0dh
                db '2) start system', 0ah, 0dh
                db '3) clock', 0ah, 0dh
                db '4) set clock', 0

        time    db 18 dup (0)

        table   dw offset sub1, offset sub2, offset sub3, offset sub4

                dw 63 dup (0)
        top     dw 0   ;stack

  jmp_boot_addr dw 0, 0ffffh

   jmp_dos_addr dw 7c00h, 0

        ;clear the screen with color black
        cls:    push cx
                push es
                push di
                push ax
                mov cx, 7d0h
                mov ax, 0b800h
                mov es, ax
                xor di, di
        cls_set:mov byte ptr es:[di], ' '
                mov byte ptr es:[di+1], 7h
                add di, 2
                loop cls_set
                pop ax
                pop di
                pop es
                pop cx
                ret
        ;print the string from ds:si on dh,dl with color cl
        print:  push ax
                push bx
                push es
                push di
                push si
                push dx
                mov ax, 0b800h
                mov es, ax
                mov al, 0a0h
                mul dh
                mov bx, ax
                xor dh, dh
                mov di, dx
                add di, dx
        print_s:mov al, ds:[si]
                cmp al, 0
                je print_ok
                cmp al, 0ah
                je print_n
                cmp al, 0dh
                je print_r
                mov byte ptr es:[bx+di], al
                mov byte ptr es:[bx+di+1], cl
                inc si
                add di, 2
                jmp short print_s
        print_n:add bx, 0a0h
                inc si
                jmp short print_s
        print_r:xor di, di
                inc si
                jmp short print_s
       print_ok:pop dx
                pop si
                pop di
                pop es
                pop bx
                pop ax
                ret

        set:    mov ax, cs
                mov ds, ax
                mov si, offset str0
                xor dx, dx
                mov cl, 7h
                call print
                mov ah, 0
                int 16h
                cmp al, 31h
                jb set
                cmp al, 34h
                ja set
                mov ah, 0
                sub al, 31h
                add al, al
                mov bx, ax
                call word ptr table[bx]
                jmp set

        sub1:   jmp dword ptr [jmp_boot_addr]
        sub2:   xor ax, ax
                mov es, ax
                mov bx, 7c00h
                mov al, 1
                mov ch, 0
                mov cl, 1
                mov dh, 0
                mov dl, 80h
                mov ah, 2
                int 13h
                jmp dword ptr [jmp_dos_addr]

       ;read current time from CMOS to data segment
       set_time:push es
                push di
                push ax
                mov ax, cs
                mov es, ax
                mov al, 9h
                mov di, 0
                call read_cmos
                mov al, 8h
                mov di, 3h
                call read_cmos
                mov al, 7h
                mov di, 6h
                call read_cmos
                mov al, 4h
                mov di, 9h
                call read_cmos
                mov al, 2h
                mov di, 0ch
                call read_cmos
                mov al, 0
                mov di, 0fh
                call read_cmos
                mov di, offset time
                mov byte ptr es:[di+2], '/'
                mov byte ptr es:[di+5], '/'
                mov byte ptr es:[di+8], ' '
                mov byte ptr es:[di+11], ':'
                mov byte ptr es:[di+14], ':'
                pop ax
                pop di
                pop es
                ret
      ;read from cmos unit al to data seg with bias di
      read_cmos:push cx
                out 70h, al
                in al, 71h
                mov ah, al
                mov cl, 4
                shr ah, cl
                and al, 0fh
                add ah, 30h
                add al, 30h
                add di, offset time
                mov byte ptr es:[di], ah
                mov byte ptr es:[di+1], al
                pop cx
                ret
        sub3:   mov cl, 7h
                call cls
       sub3_set:call set_time
                mov ax, cs
                mov ds, ax
                mov si, offset time
                mov dh, 0ch
                mov dl, 20h
                call print
                mov ah, 1h
                int 16h
                jz sub3_set
                xor ah, ah
                int 16h
                cmp ah, 1h
                je sub3_ret
                cmp ah, 3bh
                jne sub3_set
                shl cl, 1
                adc cl, 0
                jmp sub3_set
       sub3_ret:call cls
                ret

       charpush:cmp di, 17              ;di: stack top
                ja push_ret             ;push al
                mov byte ptr es:[bx+di], al
                inc di
       push_ret:ret

        charpop:cmp di, 0
                je pop_ret
                dec di
                mov byte ptr es:[bx+di], ' '
        pop_ret:jmp sub4_set

        sub4:   mov ax, cs
                mov es, ax
                mov bx, offset time
                xor di, di
                mov cx, 17
      charclear:mov byte ptr es:[bx+di], 0
                inc di
                loop charclear
                xor di, di
                call cls
                mov ds, ax              ;for print
                mov si, offset time
       sub4_set:mov cl, 7h
                xor dx, dx
                call print
                mov ah, 0
                int 16h
                cmp al, 20h
                jb nochar
                call charpush
                jmp sub4_set
        nochar: cmp ah, 0eh
                je charpop
                cmp ah, 1ch
                jne sub4_set
                mov al, 9h              ;if press enter, set CMOS
                mov di, 0
                call set_cmos
                mov al, 8h
                mov di, 3h
                call set_cmos
                mov al, 7h
                mov di, 6h
                call set_cmos
                mov al, 4h
                mov di, 9h
                call set_cmos
                mov al, 2h
                mov di, 0ch
                call set_cmos
                mov al, 0
                mov di, 0fh
                call set_cmos
                call cls
                ret
       ;set cmos with bias di, unit al. assume that es:[bx] is time
       set_cmos:out 70h, al
                mov ax, es:[bx+di]
                sub ah, 30h
                sub al, 30h
                mov cl, 4
                shl al, cl
                add al, ah
                out 71h, al
                ret
        
     main_logic:mov ax, cs
                mov ds, ax
                mov ss, ax
                mov sp, offset top
                call cls
                jmp set


    boot_sector:mov ax, 07e0h
                mov es, ax
                xor bx, bx
                mov dl, 0                        ;read from floppy
                mov dh, 0
                mov ch, 0
                mov cl, 2
                mov al, 20h
                mov ah, 2
                int 13h

                mov ax, 07e0h
                push ax
                xor ax, ax
                push ax
                retf
                db 510-($-boot_sector) dup(0)
                dw 0AA55h


        start:  mov ax, cs
                mov ds, ax
        
                mov es, ax
                mov bx, 0
                mov al, 20h
                mov ch, 0
                mov cl, 2
                mov dh, 0
                mov dl, 0
                mov ah, 3
                int 13h

                mov bx, offset boot_sector
                mov al, 1
                mov cl, 1
                mov ah, 3
                int 13h

                mov ax, 4c00h
                int 21h
code ends

end start
