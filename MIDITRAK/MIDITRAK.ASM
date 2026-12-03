; MIDITRAK v0.2 - Model III LDOS, MIT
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
cp 73
jp z,import_midi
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
title: db "MIDITRAK V0.2 - MODEL III GM1",13,0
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
help: db "1-4 CH  5/6 ROW  7/8 OCT  9/0 PROGRAM  SPACE DEL",13,"ZSXDCVGBHNJM NOTES  T TEMPO  K BAUD  P PLAY",13,"I IMPORT  L DEMO  R ERASE  Q EXIT  CLEAR STOP",0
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

; Import into staging area, then commit only after successful parse.
; First 32 sixteenth-note rows; fixed source channels 1,2,3,10.
import_midi:
call wait_release
xor a
ld (opened),a
ld (sd_port_active),a
call sd_browser
ld hl,(m_filesize+2)
ld a,h
or l
jp nz,import_bad
ld hl,(m_filesize)
ld (fileleft),hl
call parse_midi
call sd_close
ld hl,staging
ld de,pattern
ld b,128
import_copy:
ld a,(hl)
ld (de),a
inc hl
inc de
djnz import_copy
ld hl,stageprog
ld de,programs
ld b,3
import_pc_copy:
ld a,(hl)
ld (de),a
inc hl
inc de
djnz import_pc_copy
xor a
ld (row),a
ld (channel),a
ld a,60
ld (base),a
ld hl,import_ok_msg
jp notice
import_cancel:
ld hl,import_cancel_msg
jp import_fail
import_bad:
ld hl,import_bad_msg
import_fail:
ld sp,(savedsp)
push hl
call sd_close
pop hl
jp notice
checkbreak:
ld a,(0x3840)
and 6
jp nz,import_cancel
ld a,(0x429f)
and 1
jp nz,import_cancel
ret
; file byte reader, preserves BC DE HL.
fget:
push hl
ld hl,(fileleft)
ld a,h
or l
jp z,import_bad
dec hl
ld (fileleft),hl
pop hl
jp sd_rawget
; track byte reader checks both track and file boundaries.
tget:
push hl
ld hl,(trackleft)
ld a,h
or l
jp z,import_bad
dec hl
ld (trackleft),hl
pop hl
jp fget
; read a 32-bit big endian field limited to 16 bits
fword32:
call fget
or a
jp nz,import_bad
call fget
or a
jp nz,import_bad
call fget
ld h,a
call fget
ld l,a
ret
; compare fixed four-byte chunk ID using fget
magic:
ld b,4
magic_loop:
call fget
cp (hl)
jp nz,import_bad
inc hl
djnz magic_loop
ret
parse_midi:
ld hl,staging
ld b,128
xor a
stage_clear:
ld (hl),a
inc hl
djnz stage_clear
ld hl,stageprog
ld b,3
stage_clear_pc:
ld (hl),a
inc hl
djnz stage_clear_pc
ld (pcmask),a
ld hl,mthd
call magic
call fword32
ld a,h
or a
jp nz,import_bad
ld a,l
cp 6
jp nz,import_bad
call fget
or a
jp nz,import_bad
call fget
cp 2
jp nc,import_bad
ld (format),a
call fget
or a
jp nz,import_bad
call fget
or a
jp z,import_bad
cp 65
jp nc,import_bad
ld (tracks),a
ld b,a
ld a,(format)
or a
jp nz,parse_div
ld a,b
cp 1
jp nz,import_bad
parse_div:
call fget
ld h,a
call fget
ld l,a
bit 7,h
jp nz,import_bad
ld a,l
and 3
jp nz,import_bad
ld a,h
or l
jp z,import_bad
; PPQN / 4 = ticks per row
srl h
rr l
srl h
rr l
ld (step_ticks),hl
parse_track:
call checkbreak
ld hl,mtrk
call magic
call fword32
ld (trackleft),hl
ld de,(fileleft)
or a
sbc hl,de
jp c,track_ok
jp nz,import_bad
track_ok:
xor a
ld (running),a
ld (import_row),a
ld hl,0
ld (fraction),hl
event:
call vlq
; Quantize down to sixteenths, saturate at row 32.
ld a,(import_row)
cp 32
jp nc,event_status
ld de,(fraction)
add hl,de
jp c,row_end
ld de,(step_ticks)
row_loop:
or a
sbc hl,de
jp c,row_fraction
ld a,(import_row)
inc a
ld (import_row),a
cp 32
jp nc,event_status
jp row_loop
row_fraction:
add hl,de
ld (fraction),hl
jp event_status
row_end:
ld a,32
ld (import_row),a
event_status:
call tget
cp 0x80
jp nc,new_status
ld (first_data),a
ld a,(running)
or a
jp z,import_bad
ld (status_byte),a
jp channel_data
new_status:
cp 0xff
jp z,meta
cp 0xf0
jp z,sysex
cp 0xf7
jp z,sysex
cp 0xf0
jp nc,import_bad
ld (running),a
ld (status_byte),a
call data_get
ld (first_data),a
channel_data:
ld a,(status_byte)
and 0xf0
cp 0xc0
jp z,program_event
cp 0xd0
jp z,event
call data_get
ld (second_data),a
ld a,(status_byte)
and 0xf0
cp 0x90
jp nz,event
ld a,(second_data)
or a
jp z,event
ld a,(first_data)
or a
jp z,event
ld a,(import_row)
cp 32
jp nc,event
call channel_index
jp c,event
ld c,a
ld a,(import_row)
add a,a
add a,a
add a,c
ld e,a
ld d,0
ld hl,staging
add hl,de
ld a,(hl)
or a
jp nz,event
ld a,(first_data)
ld (hl),a
jp event
program_event:
; First program per mapped melodic channel, within selected window.
ld a,(import_row)
cp 32
jp nc,event
call channel_index
jp c,event
cp 3
jp z,event
ld e,a
ld d,0
ld hl,pcbits
add hl,de
ld b,(hl)
ld a,(pcmask)
and b
jp nz,event
ld a,(pcmask)
or b
ld (pcmask),a
ld hl,stageprog
add hl,de
ld a,(first_data)
ld (hl),a
jp event
channel_index:
ld a,(status_byte)
and 15
cp 3
jp c,channel_valid
cp 9
jp nz,channel_invalid
ld a,3
channel_valid:
or a
ret
channel_invalid:
scf
ret
data_get:
call tget
bit 7,a
jp nz,import_bad
ret
meta:
xor a
ld (running),a
call tget
ld (metatype),a
call vlq
ld a,(metatype)
cp 47
jp nz,skip_payload
ld a,h
or l
jp nz,import_bad
ld hl,(trackleft)
ld a,h
or l
jp nz,import_bad
ld a,(tracks)
dec a
ld (tracks),a
jp nz,parse_track
ld hl,(fileleft)
ld a,h
or l
jp nz,import_bad
ret
sysex:
xor a
ld (running),a
call vlq
skip_payload:
ld a,h
or l
jp z,event
call tget
dec hl
jp skip_payload
; Up to four-byte VLQ; reject values larger than 65535.
vlq:
ld hl,0
ld b,4
vlq_loop:
call tget
ld c,a
ld a,h
and 0xfe
jp nz,import_bad
add hl,hl
add hl,hl
add hl,hl
add hl,hl
add hl,hl
add hl,hl
add hl,hl
ld a,c
and 127
or l
ld l,a
bit 7,c
ret z
djnz vlq_loop
jp import_bad
mthd: db "MThd"
mtrk: db "MTrk"
pcbits: db 1,2,4
import_ok_msg: db 13,"IMPORTED FIRST 32 ROWS - PRESS A KEY",13,0
import_bad_msg: db 13,"UNSUPPORTED OR INVALID MIDI - NO EDITS MADE",13,0
import_cancel_msg: db 13,"IMPORT CANCELLED - PRESS A KEY",13,0
fileleft: dw 0
trackleft: dw 0
step_ticks: dw 0
fraction: dw 0
format: db 0
tracks: db 0
import_row: db 0
running: db 0
status_byte: db 0
first_data: db 0
second_data: db 0
metatype: db 0
pcmask: db 0
stageprog: ds 3
staging: ds 128
opened: db 0
m_filesize: dw 0,0
sector: ds 256
sd_browser:
xor a
ld (sd_port_active),a
ld (sd_avail),a
ld (sd_eof),a
in a,(0xff)
ld (sd_saved_port),a
or 0x10
out (0xec),a
ld a,1
ld (sd_port_active),a
xor a
out (0xc4),a
call sd_require
and 8
jp z,sd_missing
in a,(0xc3)
cp 6
jp nz,sd_missing
ld hl,sector
ld b,6
ld c,0xc2
inir
ld hl,sd_path
ld (hl),47
inc hl
ld (hl),0
sd_reopen:
call checkbreak
xor a
ld (sd_eof),a
ld hl,sd_path
call sd_strlen
inc a
ld b,a
out (0xc3),a
ld a,8
out (0xc4),a
call sd_require
ld hl,sd_path
sd_dir_send:
ld a,(hl)
out (0xc2),a
inc hl
djnz sd_dir_send
call sd_require
sd_page:
xor a
ld (sd_count),a
ld hl,sd_slots
ld (sd_slotptr),hl
sd_dir_next:
call checkbreak
ld a,9
out (0xc4),a
call sd_require
and 8
jp z,sd_dir_end
in a,(0xc3)
cp 22
jp c,sd_error
ld b,a
ld c,0xc2
ld hl,sector
inir
ld a,(sector+8)
and 14
jp nz,sd_dir_next
ld a,(sector+9)
or a
jp z,sd_dir_next
cp 46
jp z,sd_dir_next
ld hl,sector+9
ld b,13
sd_validate_name:
ld a,(hl)
or a
jp z,sd_name_ok
inc hl
djnz sd_validate_name
jp sd_dir_next
sd_name_ok:
ld a,(sector+8)
and 16
jp nz,sd_add
ld hl,sector+9
sd_ext_scan:
ld a,(hl)
or a
jp z,sd_dir_next
inc hl
cp 46
jp nz,sd_ext_scan
ld a,(hl)
and 0xdf
cp 77
jp nz,sd_dir_next
inc hl
ld a,(hl)
and 0xdf
cp 73
jp nz,sd_dir_next
inc hl
ld a,(hl)
and 0xdf
cp 68
jp nz,sd_dir_next
inc hl
ld a,(hl)
or a
jp nz,sd_dir_next
sd_add:
ld hl,(sd_slotptr)
ld a,(sector+8)
ld (hl),a
inc hl
ld de,sector+9
ld b,13
sd_slot_copy:
ld a,(de)
ld (hl),a
inc de
inc hl
djnz sd_slot_copy
ld (sd_slotptr),hl
ld a,(sd_count)
inc a
ld (sd_count),a
cp 9
jp nz,sd_dir_next
jp sd_render
sd_dir_end:
ld a,1
ld (sd_eof),a
sd_render:
ld a,31
call 0x0033
ld hl,sd_title
call print
ld hl,sd_path
call print
ld hl,sd_cr
call print
xor a
ld (sd_index),a
ld hl,sd_slots
ld (sd_slotptr),hl
sd_render_loop:
ld a,(sd_index)
ld b,a
ld a,(sd_count)
cp b
jp z,sd_render_done
ld a,b
inc a
ld (sd_index),a
ld b,a
ld a,48
sd_digit:
inc a
djnz sd_digit
call 0x0033
ld a,32
call 0x0033
ld hl,(sd_slotptr)
bit 4,(hl)
jp z,sd_render_file
ld a,47
call 0x0033
sd_render_file:
ld hl,(sd_slotptr)
inc hl
call print
ld hl,sd_cr
call print
ld hl,(sd_slotptr)
ld de,14
add hl,de
ld (sd_slotptr),hl
jp sd_render_loop
sd_render_done:
ld a,(sd_count)
or a
jp nz,sd_render_help
ld hl,sd_empty
call print
sd_render_help:
ld hl,sd_help
call print
sd_key:
call checkbreak
call 0x002b
cp 1
jp z,import_cancel
; Fold only lowercase ASCII letters; numeric selections unchanged.
cp 97
jp c,sd_key_upper
cp 123
jp nc,sd_key_upper
and 0xdf
sd_key_upper:
cp 78
jp z,sd_next_page
cp 82
jp z,sd_restart
cp 85
jp z,sd_parent
cp 49
jp c,sd_key
cp 58
jp nc,sd_key
sub 49
ld b,a
ld a,(sd_count)
cp b
jp z,sd_key
jp c,sd_key
ld a,b
ld hl,sd_slots
ld de,14
or a
jp z,sd_pick
sd_slot_seek:
add hl,de
dec a
jp nz,sd_slot_seek
sd_pick:
ld a,(hl)
ld (sd_attr),a
inc hl
ld (sd_nameptr),hl
ld hl,sd_path
call sd_strlen
cp 50
jp nc,sd_path_long
ld hl,sd_path
ld de,sd_file
call sd_copyz
ld hl,sd_path+1
ld a,(hl)
or a
jp z,sd_join
ld a,47
ld (de),a
inc de
sd_join:
ld hl,(sd_nameptr)
call sd_copyz
call sd_release
ld a,(sd_attr)
and 16
jp z,sd_open
ld hl,sd_file
ld de,sd_path
call sd_copyz
jp sd_reopen
sd_path_long:
ld hl,sd_longmsg
call print
call sd_release
jp sd_key
sd_next_page:
call sd_release
ld a,(sd_eof)
or a
jp nz,sd_key
jp sd_page
sd_restart:
call sd_release
jp sd_reopen
sd_parent:
call sd_release
ld hl,sd_path+1
ld a,(hl)
or a
jp z,sd_reopen
ld hl,sd_path
call sd_strlen
ld hl,sd_path
ld e,a
ld d,0
add hl,de
sd_parent_scan:
dec hl
ld a,(hl)
cp 47
jp nz,sd_parent_scan
ld de,sd_path
or a
sbc hl,de
ld a,h
or l
jp nz,sd_parent_nonroot
inc hl
sd_parent_nonroot:
add hl,de
ld (hl),0
jp sd_reopen
sd_release:
call checkbreak
call 0x002b
cp 1
jp z,import_cancel
or a
jp nz,sd_release
ret
sd_strlen:
ld b,0
sd_strlen_loop:
ld a,(hl)
or a
jp z,sd_strlen_done
inc hl
inc b
jp sd_strlen_loop
sd_strlen_done:
ld a,b
ret
sd_copyz:
ld a,(hl)
ld (de),a
or a
ret z
inc hl
inc de
jp sd_copyz
sd_open:
call checkbreak
ld hl,sd_file
call sd_strlen
inc a
inc a
ld b,a
out (0xc3),a
ld a,3
out (0xc4),a
call sd_require
ld a,1
ld (opened),a
out (0xc2),a
dec b
ld hl,sd_file
sd_open_send:
ld a,(hl)
out (0xc2),a
inc hl
djnz sd_open_send
call sd_require
and 8
jp z,sd_error
in a,(0xc3)
cp 4
jp z,sd_open_reply
cp 8
jp nz,sd_error
sd_open_reply:
ld b,a
ld c,0xc2
ld hl,sector
inir
ld hl,(sector)
ld (m_filesize),hl
ld hl,(sector+2)
ld (m_filesize+2),hl
xor a
ld (sd_avail),a
ld hl,sd_selectedmsg
call print
ld hl,sd_file
call print
ld hl,sd_cr
call print
ret
sd_rawget:
; Check keyboard at block boundaries and sector refills.
ld a,(sd_avail)
or a
jp z,sd_refill
push hl
dec a
ld (sd_avail),a
ld hl,(sd_readptr)
ld a,(hl)
inc hl
ld (sd_readptr),hl
pop hl
ret
sd_refill:
call checkbreak
push bc
push de
push hl
ld a,255
out (0xc3),a
ld a,4
out (0xc4),a
call sd_require
and 8
jp z,sd_error
in a,(0xc3)
or a
jp z,sd_error
ld (sd_avail),a
ld b,a
ld c,0xc2
ld hl,sector
inir
ld hl,sector
ld (sd_readptr),hl
pop hl
pop de
pop bc
jp sd_rawget
sd_wait:
push bc
ld bc,0
sd_wait_loop:
in a,(0xcf)
cp 255
jp z,sd_wait_fail
bit 7,a
jp z,sd_wait_ready
dec bc
ld a,b
or c
jp nz,sd_wait_loop
sd_wait_fail:
pop bc
scf
ret
sd_wait_ready:
pop bc
bit 0,a
jp nz,sd_wait_err
or a
ret
sd_wait_err:
scf
ret
sd_require:
call sd_wait
jp c,sd_error
ret
sd_missing:
ld hl,sd_nofrdmsg
jp import_fail
sd_error:
ld hl,sd_errmsg
jp import_fail
sd_close:
ld a,(sd_port_active)
or a
ret z
ld a,(opened)
or a
jp z,sd_restore
xor a
ld (opened),a
ld a,6
out (0xc4),a
call sd_wait
sd_restore:
ld a,(sd_saved_port)
out (0xec),a
xor a
ld (sd_port_active),a
ret
sd_title: db "MIDITRAK V0.2 - IMPORT MIDI",13,"DIRECTORY:",13,0
sd_help: db "1-9 SELECT  N NEXT  R RESTART  U UP  CLEAR/BREAK BACK",13,0
sd_empty: db "(NO MIDI FILES OR FOLDERS ON THIS PAGE)",13,0
sd_cr: db 13,0
sd_selectedmsg: db "Selected: ",0
sd_longmsg: db "Path too long. Use U to go up.",13,0
sd_nofrdmsg: db 13,"FreHD not detected or incompatible GETVER response.",13,0
sd_errmsg: db 13,"FreHD I/O error or timeout.",13,0
sd_port_active: db 0
sd_saved_port: db 0
sd_count: db 0
sd_eof: db 0
sd_index: db 0
sd_attr: db 0
sd_avail: db 0
sd_slotptr: dw 0
sd_nameptr: dw 0
sd_readptr: dw 0
sd_path: ds 64
sd_file: ds 64
sd_slots: ds 126


