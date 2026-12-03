; MIDITRACK v0.1 - Model III LDOS, MIT
; Four monophonic channels, one 32-row pattern, SMF Format 0.
org 0x6000
start:
ld (savedsp),sp
call clearbreak
call load_demo
main:
call render
key:
call 0x002b
cp 1
jp z,exit
or a
jp z,key
cp 97
jp c,dispatch
cp 123
jp nc,dispatch
and 0xdf
dispatch:
cp 81
jp z,exit
cp 80
jp z,play
cp 84
jp z,tempo
cp 75
jp z,baud
cp 82
jp z,erase
cp 76
jp z,reload
cp 53
jp z,prev
cp 54
jp z,next
cp 55
jp z,octdown
cp 56
jp z,octup
cp 57
jp z,progdown
cp 48
jp z,progup
cp 32
jp z,delete
cp 49
jp c,notes
cp 53
jp nc,notes
sub 49
ld (channel),a
ld a,60
ld b,a
ld a,(channel)
cp 3
ld a,b
jp nz,setoct
ld a,36
setoct:
ld (base),a
jp refresh
notes:
ld hl,keys
ld b,12
ld c,0
findkey:
cp (hl)
jp z,found
inc hl
inc c
djnz findkey
jp release
found:
ld a,(base)
add a,c
ld c,a
call cell
ld (hl),c
jp next
delete:
call cell
ld (hl),0
jp next
prev:
ld a,(row)
dec a
and 31
ld (row),a
jp refresh
next:
ld a,(row)
inc a
and 31
ld (row),a
jp refresh
octdown:
ld a,(base)
cp 12
jp z,refresh
sub 12
jp setoct
octup:
ld a,(base)
cp 108
jp z,refresh
ld b,12
add a,b
jp setoct
progdown:
call program_ptr
ld a,(channel)
cp 3
jp z,refresh
ld a,(hl)
dec a
and 127
ld (hl),a
jp refresh
progup:
call program_ptr
ld a,(channel)
cp 3
jp z,refresh
ld a,(hl)
inc a
and 127
ld (hl),a
jp refresh
tempo:
ld a,(speed)
inc a
cp 3
jp c,tempo_set
xor a
tempo_set:
ld (speed),a
jp refresh
baud:
ld a,(host_baud)
xor 0x11
ld (host_baud),a
jp refresh
erase:
ld hl,pattern
ld b,128
xor a
erase_loop:
ld (hl),a
inc hl
djnz erase_loop
jp refresh
reload:
call load_demo
jp refresh
refresh:
call wait_release
jp main
release:
call wait_release
jp key
wait_release:
call 0x002b
cp 1
jp z,exit
or a
jp nz,wait_release
ret
cell:
ld a,(row)
add a,a
add a,a
ld e,a
ld a,(channel)
add a,e
ld e,a
ld d,0
ld hl,pattern
add hl,de
ret
program_ptr:
ld a,(channel)
ld e,a
ld d,0
ld hl,programs
add hl,de
ret
load_demo:
ld hl,demo
ld de,pattern
ld b,128
demo_loop:
ld a,(hl)
ld (de),a
inc hl
inc de
djnz demo_loop
xor a
ld (row),a
ld (channel),a
ld a,60
ld (base),a
ld a,0
ld (programs),a
ld a,33
ld (programs+1),a
ld a,48
ld (programs+2),a
ret
; Render 8 rows of pattern, current page follows cursor.
render:
ld a,31
call putc
ld hl,title
call print
ld hl,head1
call print
ld hl,programs
ld b,3
prog_show:
ld a,(hl)
call hex
ld a,32
call putc
inc hl
djnz prog_show
ld hl,head2
call print
ld a,(base)
call notename
ld hl,head3
call print
ld a,(speed)
or a
ld hl,bpm100
jp z,bpm_show
cp 1
ld hl,bpm120
jp z,bpm_show
ld hl,bpm150
bpm_show:
call print
ld hl,baud19
ld a,(host_baud)
cp 0xff
jp z,baud_show
ld hl,baud96
baud_show:
call print
ld hl,columns
call print
ld a,(row)
and 0xf8
ld (drawrow),a
add a,a
add a,a
ld e,a
ld d,0
ld hl,pattern
add hl,de
ld (drawptr),hl
ld a,8
ld (drawcount),a
draw_loop:
ld a,(drawrow)
call hex
ld a,32
call putc
xor a
ld (drawchan),a
draw_cell:
ld a,(row)
ld b,a
ld a,(drawrow)
cp b
jp nz,draw_blank
ld a,(channel)
ld b,a
ld a,(drawchan)
cp b
jp nz,draw_blank
ld a,62
jp draw_mark
draw_blank:
ld a,32
draw_mark:
call putc
ld hl,(drawptr)
ld a,(hl)
inc hl
ld (drawptr),hl
call notename
ld hl,gap
call print
ld a,(drawchan)
inc a
ld (drawchan),a
cp 4
jp nz,draw_cell
ld a,13
call putc
ld a,(drawrow)
inc a
ld (drawrow),a
ld a,(drawcount)
dec a
ld (drawcount),a
jp nz,draw_loop
ld hl,help
jp print
putc:
push af
push bc
push de
push hl
call 0x0033
pop hl
pop de
pop bc
pop af
ret
print:
ld a,(hl)
or a
ret z
call putc
inc hl
jp print
hex:
push bc
push af
srl a
srl a
srl a
srl a
call digit
pop af
and 15
call digit
pop bc
ret
digit:
cp 10
jp c,digit_num
ld b,55
add a,b
jp putc
digit_num:
ld b,48
add a,b
jp putc
notename:
push bc
push de
push hl
or a
jp nz,note_nonzero
ld hl,empty
call print
jp note_done
note_nonzero:
ld b,47
octloop:
cp 12
jp c,note_index
sub 12
inc b
jp octloop
note_index:
add a,a
ld e,a
ld d,0
ld hl,names
add hl,de
ld a,(hl)
call putc
inc hl
ld a,(hl)
call putc
ld a,b
call putc
note_done:
pop hl
pop de
pop bc
ret
; Emit A to bounded buffer. Maximum 32*(4*4+4+4*4)+35+4 =1191 bytes.
emit:
push hl
ld hl,(outptr)
ld (hl),a
inc hl
ld (outptr),hl
pop hl
ret
generate:
ld hl,smf
ld (outptr),hl
ld hl,header
ld b,22
header_loop:
ld a,(hl)
call emit
inc hl
djnz header_loop
xor a
call emit
ld a,255
call emit
ld a,81
call emit
ld a,3
call emit
ld a,(speed)
ld b,a
add a,a
add a,b
ld e,a
ld d,0
ld hl,tempos
add hl,de
ld b,3
tempo_loop:
ld a,(hl)
call emit
inc hl
djnz tempo_loop
ld hl,programs
ld c,0
ld b,3
emit_pc:
xor a
call emit
ld a,0xc0
or c
call emit
ld a,(hl)
call emit
inc hl
inc c
djnz emit_pc
ld hl,pattern
ld (genptr),hl
ld a,32
ld (genrows),a
gen_row:
ld a,0x90
ld (eventtype),a
call emit_row
; Text meta event (empty) advances time even for an empty row.
ld a,24
call emit
ld a,255
call emit
ld a,1
call emit
xor a
call emit
ld a,0x80
ld (eventtype),a
call emit_row
ld hl,(genptr)
ld de,4
add hl,de
ld (genptr),hl
ld a,(genrows)
dec a
ld (genrows),a
jp nz,gen_row
xor a
call emit
ld a,255
call emit
ld a,47
call emit
xor a
call emit
ld hl,(outptr)
ld de,smf
or a
sbc hl,de
ld (size),hl
ld de,22
or a
sbc hl,de
ld a,h
ld (smf+20),a
ld a,l
ld (smf+21),a
ret
emit_row:
ld hl,(genptr)
ld de,channels
ld b,4
emit_cell:
ld a,(hl)
or a
jp z,emit_next
xor a
call emit
ld a,(de)
ld c,a
ld a,(eventtype)
or c
call emit
ld a,(hl)
call emit
ld a,(eventtype)
cp 0x90
ld a,0
jp nz,emit_vel
ld a,96
emit_vel:
call emit
emit_next:
inc hl
inc de
djnz emit_cell
ret
play:
call wait_release
call generate
ld a,31
call putc
ld hl,uploading
call print
xor a
out (0xe8),a
ld a,(host_baud)
out (0xe9),a
ld a,0x6f
out (0xea),a
ld a,0xa5
call send
call ack
call crc_reset
ld hl,size
ld b,4
size_loop:
ld a,(hl)
call send_crc
inc hl
djnz size_loop
call crc_send
call ack
ld hl,(size)
ld (remain),hl
ld hl,smf
ld (src),hl
block:
call abort_check
ld hl,(remain)
ld a,h
or l
jp z,uploaded
ld a,h
or a
jp nz,full
ld a,l
cp 128
jp c,got_len
full:
ld a,128
got_len:
ld (blen),a
ld a,3
ld (retry),a
retry_block:
ld a,0x42
call send
call crc_reset
ld hl,(src)
ld a,(blen)
ld b,a
send_loop:
ld a,(hl)
call send_crc
inc hl
djnz send_loop
call crc_send
call recv
cp 6
jp z,accepted
cp 0x16
jp nz,protocol_error
ld a,(retry)
dec a
ld (retry),a
jp nz,retry_block
jp protocol_error
accepted:
ld (src),hl
ld a,(blen)
ld e,a
ld d,0
ld hl,(remain)
or a
sbc hl,de
ld (remain),hl
jp block
uploaded:
ld a,0x50
call send
call recv
cp 0x10
jp nz,protocol_error
ld hl,playing_msg
call print
poll:
ld a,(0x3840)
and 6
jp nz,cancel
ld a,(0x429f)
and 1
jp nz,cancel
ld a,0x3f
call send
call recv
cp 0x10
jp nz,ended
ld a,(0x4288)
ld c,a
ld de,0
delay:
ld a,(0x3840)
and 6
jp nz,cancel
ld a,(0x4288)
sub c
cp 5
jp nc,poll
dec de
ld a,d
or e
jp nz,delay
jp poll
ended:
cp 0x11
jp nz,protocol_error
ld hl,done_msg
jp notice
cancel:
ld a,0x18
call send
call recv
cp 0x12
jp nz,protocol_error
ld hl,stop_msg
jp notice
abort_check:
ld a,(0x3840)
and 6
ret z
; Upload cancellation only at block boundary.
jp cancel
ack:
call recv
cp 6
ret z
protocol_error:
ld hl,protocol_msg
jp notice
link_error:
ld hl,link_msg
notice:
ld sp,(savedsp)
call clearbreak
call print
call wait_release
notice_key:
call 0x002b
cp 1
jp z,exit
or a
jp z,notice_key
jp refresh
exit:
ld sp,(savedsp)
call clearbreak
jp 0x402d
crc_reset:
ld de,0xffff
ret
send_crc:
; CRC-16/CCITT-FALSE in DE. x=(D xor byte); x ^= x>>4.
; new CRC=(old CRC<<8) xor (x<<12) xor (x<<5) xor x.
; No per-byte memory traffic, lookup table or eight-iteration loop.
push af
push bc
xor d
ld b,a
srl a
srl a
srl a
srl a
xor b
ld b,a
add a,a
add a,a
add a,a
add a,a
ld c,a
xor e
ld d,a
ld a,c
add a,a
xor b
ld e,a
ld a,b
srl a
srl a
srl a
xor d
ld d,a
pop bc
pop af
jp send
crc_send:
ld a,d
call send
ld a,e
jp send
send:
; UART transmitter-ready only; stop-and-wait provides software flow.
push bc
push de
ld c,a
ld de,0
send_wait:
in a,(0xea)
bit 6,a
jp nz,send_ready
dec de
ld a,d
or e
jp nz,send_wait
jp link_error
send_ready:
ld a,c
out (0xeb),a
pop de
pop bc
ret
recv:
push bc
push de
ld de,0
recv_wait:
in a,(0xea)
bit 7,a
jp nz,recv_ready
dec de
ld a,d
or e
jp nz,recv_wait
jp link_error
recv_ready:
and 0x38
jp nz,link_error
in a,(0xeb)
pop de
pop bc
ret
clearbreak:
push hl
ld hl,0x429f
res 0,(hl)
pop hl
ret
title: db "MIDITRACK V0.1 - MODEL III GM1",13,0
head1: db "PROGRAMS HEX: ",0
head2: db "  KEY: ",0
head3: db "  BPM: ",0
bpm100: db "100",0
bpm120: db "120",0
bpm150: db "150",0
baud19: db "  19200",13,0
baud96: db "  9600",13,0
columns: db "ROW  CH01    CH02    CH03    DRUM10",13,0
gap: db "    ",0
empty: db "---",0
help: db "1-4 CH  5/6 ROW  7/8 OCT  9/0 PROGRAM  SPACE DEL",13,"ZSXDCVGBHNJM NOTES  T TEMPO  K BAUD  P PLAY",13,"L DEMO  R ERASE  Q/BREAK EXIT  CLEAR STOP PLAY",0
uploading: db "UPLOADING PATTERN TO PICO",13,0
playing_msg: db "PLAYING - CLEAR/BREAK STOP",13,0
done_msg: db "COMPLETE - PRESS A KEY",13,0
stop_msg: db "STOPPED - PRESS A KEY",13,0
protocol_msg: db "PICO REJECTED/FAULT - WAIT 4S THEN KEY",13,0
link_msg: db "SERIAL TIMEOUT/RX ERROR - WAIT 4S THEN KEY",13,0
keys: db "ZSXDCVGBHNJM"
names: db "C-C#D-D#E-F-F#G-G#A-A#B-"
channels: db 0,1,2,9
tempos: db 0x09,0x27,0xc0,0x07,0xa1,0x20,0x06,0x1a,0x80
header: db "MThd",0,0,0,6,0,0,0,1,0,96,"MTrk",0,0,0,0
savedsp: dw 0
row: db 0
channel: db 0
base: db 60
speed: db 1
host_baud: db 0xff
programs: db 0,33,48,0
drawrow: db 0
drawchan: db 0
drawcount: db 0
drawptr: dw 0
outptr: dw 0
genptr: dw 0
genrows: db 0
eventtype: db 0
size: dw 0,0
remain: dw 0
src: dw 0
blen: db 0
retry: db 0
demo: db 60,36,52,36,0,0,0,42,64,0,0,38,0,0,0,42,67,36,0,36,0,0,0,42,72,0,0,38,0,0,0,42,57,33,48,36,0,0,0,42,60,0,0,38,0,0,0,42,64,33,0,36,0,0,0,42,69,0,0,38,0,0,0,42,53,29,45,36,0,0,0,42,57,0,0,38,0,0,0,42,60,29,0,36,0,0,0,42,65,0,0,38,0,0,0,42,55,31,47,36,0,0,0,42,59,0,0,38,0,0,0,42,62,31,0,36,0,0,0,42,67,0,0,38,0,0,0,42
pattern: ds 128
smf: ds 1536
