extern test_a
extern syscall_switcher
extern syscall_user_thread_exit
extern get_current_thread

;ALWAYS REMEMBER TO ADD TO THIS LIST
extern syscall0
extern syscall1
extern syscall2
extern syscall3
extern syscall4
extern syscall5
extern syscall6
extern syscall7
extern syscall8
extern syscall9
extern syscall10
extern syscall11
extern syscall12
extern syscall13
extern syscall14
extern syscall15
extern syscall16
extern syscall17
extern syscall18
extern syscall19
extern syscall20
extern syscall21
extern syscall22
extern syscall23


;ALWAYS REMEMBER TO ADD TO THIS LIST
section .data
syscall_array:
    dq syscall0
    dq syscall1
    dq syscall2
    dq syscall3
    dq syscall4
    dq syscall5
    dq syscall6
    dq syscall7
    dq syscall8
    dq syscall9
    dq syscall10
    dq syscall11
    dq syscall12
    dq syscall13
    dq syscall14
    dq syscall15
    dq syscall16
    dq syscall17
    dq syscall18
    dq syscall19
    dq syscall20
    dq syscall21
    dq syscall22
    dq syscall23

; .length: dq ($ - syscall_array) / 8;number of elements in the syscall array


section .text
[global swap_to_user_gs]
swap_to_user_gs:
ret
    mov [gs:8], rsp
    mov rsp, [gs:0]
    swapgs

[global swap_to_kernel_gs]
swap_to_kernel_gs:
ret
    swapgs
    mov [gs:0], rsp
    mov rsp, [gs:8]


[global jump_to_user]
jump_to_user:
    cli
    mov rcx, rdi
    mov r11, 0x202
    mov rsp, rsi;not sure if i'm supposed to have brackets around rsi

    o64 sysret


;put syscall_handler into LSTAR msr before calling syscall
[global syscall_handler]
syscall_handler:
    cli

    call get_current_thread
    ;HERE hardcoding values of indexing into the thread context struct
    ; mov rsp, qword [rax + 0x48];save user rsp
    mov [rax + 0x48], qword rsp



    ; CREDIT: Mathewnd/Astral
    ; on entry, interrupts are disabled automatically by SCE
    ; registers:
    ;   rcx = user rip
    ;   r11 = user rflags
    ;   
    ;   rax = syscall number
    ;   rdi = arg1
    ;   rsi = arg2
    ;   rdx = arg3


    ;   r10 = arg4
    ;   r8  = arg5
    ;   r9  = arg6

    ; saving the syscall number on cr2 is cursed but we need this extra register
    ; and taking a page fault here would result in a triple fault anyways
    ; because it's still using the user stack
    mov  cr2, rax
    ; rax can be used just fine now

    call get_current_thread
    ;HERE hardcoding values of indexing into the thread context struct
    mov rax, qword [rax + 0x40];kernel rsp

    xchg rsp, rax ; switch stack pointers

    ;we save USER rsp here in rax because of xchg
    push rax

    push rbx
    push rbp
    push r12
    push r13
    push r14
    push r15

    push r11
    push rcx

    ;we do NOT push rax again
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    push rbp
    push r8
    push r9
    push r10
    push r11
    push r12
    push r13
    push r14
    push r15


    mov rcx, r10;this is because C's 4th arg is rcx but system v abi's 4th arg is r10. we're calling a C function from here so we take the value in r10 and move it into rcx


    ;i used nyaux's syscall handler as inspiration
    call [syscall_array + rdi * 8]
    
    cli




    pop r15
    pop r14
    pop r13
    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    pop rbp
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    ;we do NOT pop rax because rax is currently storing our ret

    pop rcx
    pop r11

    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    pop rbx

    ;restore rsp via the first pushed rax
    pop rsp

    o64 sysret