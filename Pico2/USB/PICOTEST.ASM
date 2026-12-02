; PICOTEST v0.1 - Model III LDOS 5.3.1, raw MIDI 8N1
; 6=9600, 9=19200. BREAK exits with channel 1 panic.
org 0x6000
start:
ld (savedsp),sp
ld hl,0x429f
res 0,(hl)
ld hl,banner
call print
choose:
ld a,(0x3840)
and 4
jp nz,exit
call 0x002b
cp 54
jp z,slow
cp 57
jp nz,choose
ld a,0xff
jp configure
slow:
ld a,0xee
configure:
push af
xor a
out (0xe8),a
pop af
out (0xe9),a
ld a,0x6f
out (0xea),a
ld hl,playingmsg
call print
ld hl,programs
ld (patchptr),hl
cycle:
ld hl,(patchptr)
ld a,(hl)
cp 255
jp nz,patchok
ld hl,programs
ld a,(hl)
patchok:
ld (patch),a
inc hl
ld (patchptr),hl
ld a,0xc0
call send
ld a,(patch)
call send
ld hl,scale
scaleloop:
ld a,(hl)
cp 255
jp z,chord
ld (note),a
ld a,0x90
call send
ld a,(note)
call send
ld a,90
call send
ld b,6
call delay
ld a,0x80
call send
ld a,(note)
call send
xor a
call send
ld b,2
call delay
inc hl
jp scaleloop
chord:
ld hl,chordnotes
chordon:
ld a,(hl)
cp 255
jp z,hold
ld a,0x90
call send
ld a,(hl)
call send
ld a,85
call send
inc hl
jp chordon
hold:
ld b,25
call delay
ld hl,chordnotes
chordoff:
ld a,(hl)
cp 255
jp z,pause
ld a,0x80
call send
ld a,(hl)
call send
xor a
call send
inc hl
jp chordoff
pause:
ld b,6
call delay
jp cycle
delay:
push hl
push de
ld a,(0x4288)
ld c,a
tick:
call checkbreak
ld a,(0x4288)
cp c
jp z,tick
ld c,a
djnz tick
pop de
pop hl
ret
checkbreak:
ld a,(0x3840)
and 4
jp nz,panic
ld a,(0x429f)
and 1
jp nz,panic
ret
send:
push bc
push de
ld c,a
ld de,0
txwait:
in a,(0xea)
bit 6,a
jp nz,txready
dec de
ld a,d
or e
jp nz,txwait
ld hl,timeoutmsg
call print
jp exit
txready:
ld a,c
out (0xeb),a
pop de
pop bc
ret
panic:
ld a,0xb0
call send
ld a,120
call send
xor a
call send
ld a,0xb0
call send
ld a,123
call send
xor a
call send
exit:
ld sp,(savedsp)
ld hl,0x429f
res 0,(hl)
jp 0x402d
print:
ld a,(hl)
or a
ret z
push hl
call 0x0033
pop hl
inc hl
jp print
banner: db 13,"PICOTEST v0.1 - PICO 2 USB MIDI",13,"6=9600  9=19200  BREAK=EXIT",13,0
playingmsg: db 13,"SCALE / CHORD / PROGRAM TEST - BREAK EXIT",13,0
timeoutmsg: db 13,"UART TX TIMEOUT",13,0
programs: db 0,19,48,52,255
scale: db 60,62,64,65,67,69,71,72,71,69,67,65,64,62,255
chordnotes: db 60,64,67,255
savedsp: dw 0
patchptr: dw 0
patch: db 0
note: db 0
