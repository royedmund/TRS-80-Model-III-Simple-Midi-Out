; PICOMIDI v2.0 native SMF uploader. MIT. Model III / FreHD.
; FreHD browser/read routines derived from maintained GMIDI.
; A5 handshake, 4-byte little endian size + CRC, B blocks, P play.
org 0x6000
start:
ld (savedsp),sp
xor a
ld (opened),a
ld (sd_port_active),a
ld (return_flag),a
ld (native_playing),a
ld (cts_invert),a
call clearbreak
call sd_browser
selected:
ld hl,native_menu
call print
choose:
call checkbreak
call 0x002b
cp 1
jp z,stop_playback
and 0xdf
cp 80
jp z,flip_cts
cp 70
jp z,fast
cp 68
jp z,normal
; ENTER is unchanged by AND DFh
cp 13
jp nz,choose
normal:
ld a,0xee
jp setup
fast:
ld a,0xff
jp setup
flip_cts:
ld a,(cts_invert)
xor 128
ld (cts_invert),a
ld hl,cts_msg
call print
jp choose
setup:
push af
xor a
out (0xe8),a
pop af
out (0xe9),a
ld a,0x6f
out (0xea),a
ld hl,(m_filesize+2)
ld a,h
or a
jp nz,file_big
ld a,l
cp 4
jp c,size_ok
jp nz,file_big
ld hl,(m_filesize)
ld a,h
or l
jp nz,file_big
size_ok:
ld hl,upload_msg
call print
ld a,0xa5
call send
call ack
call crc_reset
ld hl,m_filesize
ld b,4
size_loop:
ld a,(hl)
call send_crc
inc hl
djnz size_loop
call crc_send
call ack
ld hl,(m_filesize)
ld (left),hl
ld hl,(m_filesize+2)
ld (left+2),hl
xor a
ld (blocks_done),a
block:
call checkbreak
ld hl,(left+2)
ld a,h
or l
jp nz,full_block
ld hl,(left)
ld a,h
or a
jp nz,full_block
ld a,l
or a
jp z,uploaded
cp 128
jp c,block_count
full_block:
ld a,128
block_count:
ld (block_len),a
ld a,0x42
call send
call crc_reset
ld a,(block_len)
ld b,a
block_loop:
call sd_rawget
call send_crc
djnz block_loop
call crc_send
call ack
ld a,(blocks_done)
inc a
ld (blocks_done),a
and 15
jp nz,block_account
ld a,46
call 0x0033
block_account:
ld a,(block_len)
ld e,a
ld d,0
ld hl,(left)
or a
sbc hl,de
ld (left),hl
ld hl,(left+2)
ld de,0
sbc hl,de
ld (left+2),hl
jp block
uploaded:
ld a,0x55
call send
call recv
sub 128
jp c,protocol_error
cp 101
jp nc,protocol_error
ld (buffer_pct),a
ld hl,buffer_msg
call print
ld a,(buffer_pct)
ld b,48
pct_hundreds:
cp 100
jp c,pct_tens_init
sub 100
inc b
pct_tens_init:
push af
ld a,b
call 0x0033
pop af
ld b,48
pct_tens:
cp 10
jp c,pct_emit
sub 10
inc b
jp pct_tens
pct_emit:
push af
ld a,b
call 0x0033
pop af
ld b,48
add a,b
call 0x0033
ld a,37
call 0x0033
ld hl,validated_msg
call print
ld a,0x50
call send
call recv
cp 0x10
jp nz,protocol_error
ld a,1
ld (native_playing),a
ld hl,playing_msg
call print
play_poll:
call checkbreak
ld a,0x3f
call send
call recv
cp 0x10
jp nz,play_done
; Poll every 5 LDOS ticks. Fallback loop bounded if timer stopped.
ld a,(0x4288)
ld c,a
ld de,0
poll_delay:
call checkbreak
ld a,(0x4288)
sub c
cp 5
jp nc,play_poll
dec de
ld a,d
or e
jp nz,poll_delay
jp play_poll
play_done:
ld b,a
xor a
ld (native_playing),a
ld a,b
cp 0x11
jp nz,protocol_error
jp end_ok
end_ok:
ld hl,done_msg
ld a,1
ld (return_flag),a
jp finish
ack:
call recv
cp 6
ret z
protocol_error:
xor a
ld (return_flag),a
ld hl,protocol_msg
jp finish
crc_reset:
push hl
ld hl,0xffff
ld (crc),hl
pop hl
ret
send_crc:
; Preserve HL and BC; CRC-16/CCITT-FALSE.
push af
push hl
push bc
ld hl,(crc)
xor h
ld h,a
ld b,8
crc_loop:
add hl,hl
jp nc,crc_next
ld a,h
xor 0x10
ld h,a
ld a,l
xor 0x21
ld l,a
crc_next:
djnz crc_loop
ld (crc),hl
pop bc
pop hl
pop af
jp send
crc_send:
push hl
ld hl,(crc)
ld a,h
call send
ld a,l
call send
pop hl
ret
send:
push bc
push de
ld c,a
ld de,0
send_wait:
in a,(0xea)
bit 6,a
jp z,send_retry
ld a,(cts_invert)
ld b,a
in a,(0xe8)
xor b
bit 7,a
jp nz,send_ready
send_retry:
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
link_error:
xor a
ld (native_playing),a
ld (return_flag),a
ld hl,link_msg
jp finish
file_big:
ld hl,big_msg
jp finish
bad:
ld hl,sd_errmsg
jp finish
checkbreak:
ld a,(0x3840)
and 6
jp nz,key_special
ld a,(0x429f)
and 1
ret z
stop_playback:
xor a
ld (return_flag),a
ld hl,stop_msg
jp finish
key_special:
and 4
jp nz,stop_playback
ld a,(native_playing)
or a
jp z,stop_playback
ld a,(opened)
or a
ret z
ld a,1
ld (return_flag),a
ld hl,stop_msg
jp finish
clearbreak:
push hl
ld hl,0x429f
res 0,(hl)
pop hl
ret
finish:
ld sp,(savedsp)
push hl
ld a,(native_playing)
or a
jp z,closefile
xor a
ld (native_playing),a
ld a,0x18
call send
call recv
closefile:
call sd_close
pop hl
call print
ld a,(return_flag)
or a
jp z,exit
xor a
ld (return_flag),a
wait_release:
ld a,(0x3840)
and 2
jp nz,wait_release
in a,(0xff)
ld (sd_saved_port),a
or 0x10
out (0xec),a
ld a,1
ld (sd_port_active),a
call sd_reopen
jp selected
exit:
call clearbreak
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
native_menu: db 13,"PICOMIDI V2.0 NATIVE FILE PLAYER",13,"ENTER/D 9600  F 19200  P CTS POLARITY",13,"CLEAR LIST  BREAK EXIT",13,0
cts_msg: db 13,"CTS POLARITY TOGGLED",13,0
upload_msg: db 13,"UPLOADING ORIGINAL MIDI FILE...",13,0
validated_msg: db 13,"UPLOAD COMPLETE - VALIDATING ON PICO",13,0
playing_msg: db 13,"PLAYING ON PICO - CLEAR LIST  BREAK EXIT",13,0
done_msg: db 13,"END OF MIDI FILE",13,0
stop_msg: db 13,"STOPPED - IF UPLOADING, WAIT 4S BEFORE RETRY",13,0
link_msg: db 13,"SERIAL TIMEOUT OR RX ERROR - WAIT 4S BEFORE RETRY",13,0
protocol_msg: db 13,"PICO REJECTED FILE OR CRC - WAIT 4S BEFORE RETRY",13,0
big_msg: db 13,"FILE EXCEEDS 256 KIB NATIVE LIMIT",13,0
savedsp: dw 0
native_playing: db 0
return_flag: db 0
opened: db 0
cts_invert: db 0
crc: dw 0
buffer_msg: db 13,"PICO FILE BUFFER USED: ",0
buffer_pct: db 0
blocks_done: db 0
block_len: db 0
left: dw 0,0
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
jp z,stop_playback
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
jp z,stop_playback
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
; Check keyboard on each event, each sector refill and each budget borrow.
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
jp z,bad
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
ld a,(sd_avail)
dec a
ld (sd_avail),a
ld hl,(sd_readptr)
ld a,(hl)
inc hl
ld (sd_readptr),hl
pop hl
pop de
pop bc
ret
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
jp finish
sd_error:
ld hl,sd_errmsg
jp finish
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
jp nc,sd_restore
; A failed CLOSE must not attempt a new OPEN on the old file handle.
ld a,(return_flag)
or a
jp z,sd_restore
xor a
ld (return_flag),a
ld hl,sd_errmsg
call print
sd_restore:
ld a,(sd_saved_port)
out (0xec),a
xor a
ld (sd_port_active),a
ret
sd_title: db "PICOMIDI V2 - FREHD SD CARD",13,"DIRECTORY:",13,0
sd_help: db "1-9 SELECT  N NEXT  R RESTART  U UP  BREAK EXIT",13,0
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

