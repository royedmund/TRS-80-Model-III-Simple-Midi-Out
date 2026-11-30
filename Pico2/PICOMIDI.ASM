; PICOMIDI v1.1 - Pico 2 burst transport with CTS, derived from GMIDI v0.9.
; No instrument, channel, bank, pitch or percussion remapping.
; Original project code, MIT license.
; Format 0 streaming; Format 1 hybrid RAM/SD conversion (1-16 tracks); PPQN; 32-bit MTrk length, 16-bit event delta/length VLQs.
; MIDI only. No cassette OUT. Existing UART at 9600 or experimental 19200, Nano MIDI at 31250.
; GS DT1/GM1/GM2 and selected universal SysEx validation, bounded message buffer, receiver gap.
; All modes use matching GMIDI Nano firmware.
; Clock is generated on the Nano; original channel and supported SysEx payload unchanged.
; No CRC/sequence framing. Wire running status is preserved; screen refresh
; only during tick waits. No per-byte hex monitor in this version.
; Manual reference: Roland SC-55 Owner's Manual pp. 18-24, 40-41, 66-84.
; FreHD browser/reader credited to George Phillips and Frederic Vecoven.
org 0x6000
start:
ld (savedsp),sp
xor a
ld (opened),a
ld (playing),a
ld (running),a
ld (tx_status),a
ld (display_on),a
ld (buffered),a
ld (natural_end),a
ld (highbaud),a
ld (init_mode),a
ld a,54
ld (dash_mode),a
xor a
    ld (return_flag),a
    ld (sd_port_active),a
    call clearbreak
push hl
ld hl,banner
call print
pop hl
call checkbreak
call sd_browser
parse_header:
; Restore SD reader even after CLEAR from a converted file.
ld hl,sd_rawget
ld (rawget+1),hl
ld hl,header
ld b,9
header_loop:
call rawget
cp (hl)
jp nz,bad
inc hl
djnz header_loop
call rawget
cp 2
jp nc,bad
ld (m_format),a
call rawget
or a
jp nz,bad
call rawget
or a
jp z,bad
cp 17
jp nc,bad
ld (m_tracks),a
ld a,(m_format)
or a
jp nz,header_division
ld a,(m_tracks)
cp 1
jp nz,bad
header_division:
call rawget
ld d,a
call rawget
ld e,a
ld a,d
and 0x80
jp nz,bad
ld a,d
or e
jp z,bad
ld (division),de
ld a,(m_format)
or a
jp z,header_format0
call m_convert
jp playback_prompt
header_format0:
ld hl,tracktag
ld b,4
track_loop:
call rawget
cp (hl)
jp nz,bad
inc hl
djnz track_loop
; MTrk length is a full 32-bit big-endian integer.
call rawget
ld d,a
call rawget
ld e,a
ld (remaining+2),de
call rawget
ld d,a
call rawget
ld e,a
ld (remaining),de
playback_prompt:
xor a
ld (flow_cleanup),a
; Keep the last chosen initialisation and transport for this session.
ld hl,prompt
call print
ld a,(dash_mode)
call 0x0033
ld hl,default_end
call print
ask:
call checkbreak
call 0x002b
cp 1
jp z,stop_playback
cp 13
jp z,repeat_mode
cp 54
jp c,ask_letter
cp 58
jp c,choose_mode
ask_letter:
and 0xdf
cp 71
jp z,select_gm1
cp 72
jp z,select_gm2
cp 70
jp z,select_file
cp 80
jp z,cts_toggle
jp ask
cts_toggle:
ld a,(cts_invert)
xor 128
ld (cts_invert),a
ld hl,cts_highmsg
or a
jp z,show_selection
ld hl,cts_lowmsg
jp show_selection
repeat_mode:
ld a,(dash_mode)
choose_mode:
ld (dash_mode),a
    cp 56
    jp z,fastclock25
    cp 57
    jp z,fastclock30
    cp 54
    jp z,clock25
    cp 55
    jp z,clock30
jp ask
select_gm1:
ld a,1
ld (init_mode),a
ld hl,init_msg1
jp show_selection
select_gm2:
ld a,3
ld (init_mode),a
ld hl,init_msg2
jp show_selection
select_file:
xor a
ld (init_mode),a
ld hl,init_msgf
show_selection:
call print
jp ask
hz30:
    ld de,33333
jp make_threshold
fastclock25:
ld a,1
ld (highbaud),a
jp clock25
fastclock30:
ld a,1
ld (highbaud),a
jp clock30
clock25:
ld a,25
ld (buffered),a
jp hz25
clock30:
ld a,30
ld (buffered),a
jp hz30
buf25:
ld a,0xfd ; fast Nano START 25 Hz
ld (buffered),a
jp hz25
buf30:
ld a,0xf9 ; fast Nano START 30 Hz
ld (buffered),a
jp hz30
hz25:
ld de,40000
make_threshold:
ld bc,(division)
ld hl,0
ld (threshold+2),hl
; 16-bit MSB-first multiply: bounded 16 rounds instead of PPQN additions.
ld a,16
threshold_loop:
push af
call checkbreak
add hl,hl
push hl
ld hl,(threshold+2)
adc hl,hl
ld (threshold+2),hl
pop hl
push hl
ld h,b
ld l,c
add hl,hl
ld b,h
ld c,l
pop hl
jp nc,threshold_next
add hl,de
jp nc,threshold_next
push hl
ld hl,(threshold+2)
inc hl
ld (threshold+2),hl
pop hl
threshold_next:
pop af
dec a
jp nz,threshold_loop
ld (threshold),hl
ld hl,0
ld (phase),hl
ld (phase+2),hl
ld hl,0xa120
ld (tempo),hl
ld hl,7
ld (tempo+2),hl
call scale_tempo
call checkbreak
xor a
out (0xe8),a
ld a,(highbaud)
or a
ld a,0xee
jp z,baud_set
ld a,0xff
baud_set:
out (0xe9),a
ld a,0x6f
out (0xea),a
; Reset transport before each song without changing receiver mapping.
ld a,0xfe
call send
call reset_guard
call checkbreak
ld a,1
ld (playing),a
ld hl,playingmsg
call print
call init_display
call start_buffer
ld a,(0x4288)
    ld (target),a
call init_init
next_event:
call checkbreak
call vlq
ld b,h
ld c,l
call delay_ticks
call get
cp 0xff
jp z,meta
cp 0xf0
jp z,sysex_f0
cp 0xf7
jp z,sysex
cp 0xf0
jp nc,bad
bit 7,a
jp z,run_data
ld (running),a
call get
jp first_data
run_data:
ld c,a
ld a,(running)
or a
jp z,bad
ld a,c
first_data:
bit 7,a
jp nz,bad
ld (data1),a
ld a,(running)
and 0xe0
cp 0xc0
jp z,one_data
call get
bit 7,a
jp nz,bad
ld (data2),a
; Forward every channel including channel 10.
call send_status
ld a,(data1)
call send_midi
ld a,(data2)
call send_midi
call observe_three
jp next_event
one_data:
call send_status
ld a,(data1)
call send_midi
call observe_two
jp next_event
meta:
xor a
ld (running),a
call get
ld (metatype),a
call vlq
ld a,(metatype)
cp 0x2f
jp z,endtrack
cp 0x51
jp nz,skip
ld a,h
or a
jp nz,bad
ld a,l
cp 3
jp nz,bad
call get
ld (tempo+2),a
call get
ld (tempo+1),a
call get
ld (tempo),a
ld hl,(tempo)
ld a,(tempo+2)
or h
or l
jp z,bad
call scale_tempo
call clock_tempo
jp next_event
endtrack:
ld a,h
or l
jp nz,bad
ld a,1
ld (natural_end),a
ld hl,finishedmsg
jp finish
; Buffer a complete F0 event before transmitting. GM1/GM2 On, GM Off,
; broadcast Master Volume/Fine Tuning and restricted GS DT1 are admitted.
; No raw F7 escape, split SysEx or arbitrary bulk/other-model messages.
init_init:
    ; Per-song startup: 0=file-controlled, 1=GM1, 3=GM2.
    ; Use active transport; preserve file events and channel assignments.
    ld a,(init_mode)
    or a
    ret z
    ld (init_reset+4),a
    xor a
    ld (tx_status),a
    ld hl,init_reset
    ld b,6
init_init_loop:
    ld a,(hl)
    call send_midi
    inc hl
    djnz init_init_loop
    ; Four nominal ticks including the reset interval.
    call wait_tick
    call wait_tick
    call wait_tick
    call wait_tick
    ret
init_reset: db 0xf0,0x7e,0x7f,0x09,0x03,0xf7

sysex_f0:
    xor a
    ld (running),a
    call vlq
    ld a,h
    or a
    jp nz,skip
    ld a,l
    cp 5
    jp c,skip
    cp 129
    jp nc,skip
    ld (sxlen),a
    ld b,a
    ld hl,sxdata
sxread:
    call get
    ld (hl),a
    inc hl
    djnz sxread
    dec hl
    ld a,(hl)
    cp 0xf7
    jp nz,next_event
    ; Validate all interior bytes are seven-bit data.
    ld a,(sxlen)
    dec a
    ld b,a
    ld hl,sxdata
sxclean:
    bit 7,(hl)
    jp nz,next_event
    inc hl
    djnz sxclean
    ld a,(sxdata)
    cp 0x7e
    jp z,sxgm
    cp 0x7f
    jp z,sxmaster
    cp 0x41
    jp nz,next_event
    ld a,(sxlen)
    cp 10
    jp c,next_event
    ld a,(sxdata+1)
    cp 32
    jp nc,next_event
    ld a,(sxdata+2)
    cp 0x42
    jp nz,next_event
    ld a,(sxdata+3)
    cp 0x12
    jp nz,next_event
    ld a,(sxdata+4)
    cp 0x40
    jp z,sxchecksum
    cp 0x41
    jp nz,next_event
sxchecksum:
    ; Roland checksum = negative sum of address and data modulo 128.
    ; Sum address, data, checksum; accepted iff low seven bits are zero.
    ld a,(sxlen)
    sub 5
    ld b,a
    ld hl,sxdata+4
    ld c,0
sxsum:
    ld a,(hl)
    add a,c
    ld c,a
    inc hl
    djnz sxsum
    and 127
    jp nz,next_event
    jp sxsend
sxgm:
    ld a,(sxlen)
    cp 5
    jp nz,next_event
    ld a,(sxdata+2)
    cp 9
    jp nz,next_event
    ld a,(sxdata+3)
    ; Universal GM1 On, GM Off, GM2 On. Preserve addressed device.
    cp 1
    jp c,next_event
    cp 4
    jp nc,next_event
    jp sxsend
sxmaster:
    ; Universal broadcast Master Volume (01)
    ; and Master Fine Tuning (03). Exact length and seven-bit data.
    ld a,(sxlen)
    cp 7
    jp nz,next_event
    ld a,(sxdata+1)
    cp 0x7f
    jp nz,next_event
    ld a,(sxdata+2)
    cp 4
    jp nz,next_event
    ld a,(sxdata+3)
    cp 1
    jp z,sxsend
    cp 3
    jp nz,next_event
sxsend:
    call checkbreak
    xor a
    ld (tx_status),a
    ld a,0xf0
    call send_midi
    ld hl,sxdata
    ld a,(sxlen)
    ld b,a
sxout:
    ld a,(hl)
    call send_midi
    inc hl
    djnz sxout
    ; Parameter writes may change channel state; show unknown until the
    ; next explicit program/bank selection, conservatively.
    call clear_parts
    ; Allow at least two nominal ticks of receiver processing time.
    ; In raw mode resynchronise to the actual clock before the gap.
    ; In buffered mode schedule the gap using the transmitted tick tokens.
    ld a,(buffered)
    or a
    jp nz,sxgap
    ld a,(0x4288)
    ld (target),a
sxgap:
    call wait_tick
    call wait_tick
    jp next_event
sysex:
xor a
ld (running),a
call vlq
skip:
ld a,h
or l
jp z,next_event
call get
dec hl
jp skip
; Most musical deltas are one-byte VLQs. Avoid seven shifts in that case.
vlq:
call get
ld l,a
ld h,0
bit 7,a
ret z
and 0x7f
ld l,a
ld b,2
vlq_loop:
call get
ld c,a
add hl,hl
jp c,bad
add hl,hl
jp c,bad
add hl,hl
jp c,bad
add hl,hl
jp c,bad
add hl,hl
jp c,bad
add hl,hl
jp c,bad
add hl,hl
jp c,bad
and 0x7f
or l
ld l,a
bit 7,c
ret z
djnz vlq_loop
jp bad
scale_tempo:
ld hl,(tempo)
ld de,(tempo+2)
add hl,hl
ld b,h
ld c,l
ld h,d
ld l,e
adc hl,hl
ld d,h
ld e,l
ld h,b
ld l,c
add hl,hl
ld b,h
ld c,l
ld h,d
ld l,e
adc hl,hl
ld d,h
ld e,l
ld h,b
ld l,c
ld (tempo4),hl
ld (tempo4+2),de
add hl,hl
ld b,h
ld c,l
ld h,d
ld l,e
adc hl,hl
ld d,h
ld e,l
ld h,b
ld l,c
add hl,hl
ld b,h
ld c,l
ld h,d
ld l,e
adc hl,hl
ld d,h
ld e,l
ld h,b
ld l,c
ld (tempo16),hl
ld (tempo16+2),de
add hl,hl
ld b,h
ld c,l
ld h,d
ld l,e
adc hl,hl
ld d,h
ld e,l
ld h,b
ld l,c
add hl,hl
ld b,h
ld c,l
ld h,d
ld l,e
adc hl,hl
ld d,h
ld e,l
ld h,b
ld l,c
add hl,hl
ld b,h
ld c,l
ld h,d
ld l,e
adc hl,hl
ld d,h
ld e,l
ld h,b
ld l,c
ld (tempo128),hl
ld (tempo128+2),de
ret
delay_ticks:
ld a,b
or c
jp z,pico_flush_wait
call checkbreak
ld a,b
or a
jp nz,delay128
ld a,c
cp 128
jp nc,delay128
cp 16
jp nc,delay16
cp 4
jp nc,delay4
dec bc
push bc
ld de,(tempo)
ld bc,(tempo+2)
jp delay_add
delay128:
ld hl,0xff80
add hl,bc
ld b,h
ld c,l
push bc
ld de,(tempo128)
ld bc,(tempo128+2)
jp delay_add
delay16:
ld hl,0xfff0
add hl,bc
ld b,h
ld c,l
push bc
ld de,(tempo16)
ld bc,(tempo16+2)
jp delay_add
delay4:
ld hl,0xfffc
add hl,bc
ld b,h
ld c,l
push bc
ld de,(tempo4)
ld bc,(tempo4+2)
jp delay_add
delay_add:
ld hl,(phase)
add hl,de
ld (phase),hl
ld hl,(phase+2)
adc hl,bc
ld (phase+2),hl
phase_compare:
ld hl,(phase)
ld de,(threshold)
or a
sbc hl,de
push hl
ld hl,(phase+2)
ld de,(threshold+2)
sbc hl,de
jp c,phase_less
ld (phase+2),hl
pop hl
ld (phase),hl
call pico_queue_tick
jp phase_compare
phase_less:
pop hl
pop bc
jp delay_ticks
; A bounded burst contains one pending MIDI group and up to seven
; subsequent silent intervals (or eight if no pending MIDI).
; Send all known intervals BEFORE pacing locally. No unbounded lookahead:
; the existing LDOS timer, keyboard checks and dashboard remain active.
pico_queue_tick:
ld a,(pico_pending)
inc a
ld (pico_pending),a
cp 8
ret c
pico_flush_wait:
ld a,(pico_pending)
or a
ret z
call checkbreak
ld a,(frame_len)
or a
jp z,pico_empty_batch
call frame_tick
ld a,(pico_pending)
dec a
jp z,pico_wait_batch
jp pico_run
pico_empty_batch:
ld a,(pico_pending)
pico_run:
push af
ld a,0xf4
call send
pop af
call send
pico_wait_batch:
call wait_clock
ld a,(pico_pending)
dec a
ld (pico_pending),a
jp nz,pico_wait_batch
ret
wait_tick:
; Explicit receiver reset gap retains immediate single-frame pacing.
call frame_tick
wait_clock:
ld a,(target)
inc a
ld (target),a
wait_loop:
call checkbreak
ld a,(target)
ld b,a
ld a,(0x4288)
sub b
    bit 7,a
    jp nz,wait_loop
    call buffer_tick
    ; If behind the deadline, catch up before rendering the dashboard.
    ld a,(target)
    ld b,a
    ld a,(0x4288)
    sub b
    ret nz
    call refresh_notes
    ret
checkbreak:
; Physical CLEAR bit 1, BREAK bit 2. Same normal polling cost.
ld a,(0x3840)
and 6
jp nz,key_special
ld a,(0x429f)
and 1
ret z
stop_playback:
xor a
ld (natural_end),a
ld (return_flag),a
ld hl,stoppedmsg
jp finish
key_special:
    and 4
    jp nz,stop_playback
    ld a,(0x429f)
    and 1
    jp nz,stop_playback
    ld a,(playing)
    or a
    jp nz,clear_to_menu
    ld a,(opened)
    or a
    ret z
clear_to_menu:
    ld a,1
    ld (return_flag),a
    ld hl,clearmsg
    jp finish
clearbreak:
push hl
ld hl,0x429f
res 0,(hl)
pop hl
ret
get:
    ; Fast path: only the least significant byte changes in 255/256 reads.
    ; Full 32-bit checked borrow path also polls keyboard during long skips.
    ld a,(remaining)
    or a
    jp z,get_borrow
    dec a
    ld (remaining),a
    jp rawget
get_borrow:
    call checkbreak
    push hl
    ld hl,(remaining)
    ld a,h
    or l
    jp nz,get_low
    ld hl,(remaining+2)
    ld a,h
    or l
    jp z,bad
    dec hl
    ld (remaining+2),hl
    ld hl,0
get_low:
    dec hl
    ld (remaining),hl
    pop hl
rawget:
jp sd_rawget
start_buffer:
; Restore direct sender for every new song (including CLEAR to raw).
; Patch only the JP operand in writable Model III RAM, no extra per-byte
; dispatch in the existing raw/legacy paths.
ld hl,send
ld (send_midi+1),hl
xor a
ld (frame_len),a
ld (pico_pending),a
ld hl,frame_data
ld (frame_ptr),hl
ld a,(buffered)
or a
ret z
bit 7,a
jp nz,legacy_start
ld a,0xf6
call send
ld a,(buffered)
ld c,64
add a,c
call send
ld hl,frame_midi
ld (send_midi+1),hl
ret
legacy_start:
jp send
buffer_tick:
ld a,(buffered)
or a
ret z
bit 7,a
ret z
ld a,0xf8
jp send
; Framed protocol: F1 + 6 nibbles, most significant first.
; Tempo applies to the next interval; clock starts at default 500000.
clock_tempo:
ld a,(buffered)
or a
ret z
bit 7,a
ret nz
ld a,0xf1
call send
ld hl,tempo+2
ld b,3
clock_tempo_loop:
ld a,(hl)
srl a
srl a
srl a
srl a
call send
ld a,(hl)
and 15
call send
dec hl
djnz clock_tempo_loop
ret
; Collect only actual MIDI payload, preserving all existing bytes/order.
frame_midi:
; Keep a write cursor: avoid BC save/restore and address arithmetic per byte.
push hl
push af
ld a,(frame_len)
cp 127
jp nc,frame_overflow
inc a
ld (frame_len),a
ld hl,(frame_ptr)
pop af
ld (hl),a
inc hl
ld (frame_ptr),hl
pop hl
ret
frame_overflow:
ld hl,frame_error
jp finish
frame_tick:
ld a,(buffered)
or a
ret z
bit 7,a
ret nz
call checkbreak
ld a,0xf2
; Send complete group, including empty groups, before timer wait.
frame_flush:
push bc
push hl
call send
ld a,(frame_len)
call send
or a
jp z,frame_done
ld b,a
ld hl,frame_data
frame_loop:
ld a,(hl)
call send
inc hl
djnz frame_loop
frame_done:
xor a
ld (frame_len),a
ld hl,frame_data
ld (frame_ptr),hl
pop hl
pop bc
ret
; Independent wire running status in both raw and timed modes.
send_status:
    ld a,(running)
push hl
ld hl,tx_status
cp (hl)
jp z,send_status_same
ld (hl),a
pop hl
jp send_midi
send_status_same:
pop hl
ret
; Forward musical bytes directly, without per-byte monitor work.
send_midi:
jp send
send:
; CTS is read-only E8 bit 7; EA bit 6 is UART holding register empty.
; Fast path polls both before each byte. Never bypass CTS on abort/reset.
push bc
ld c,a
in a,(0xea)
bit 6,a
jp z,flow_wait_init
ld a,(cts_invert)
ld b,a
in a,(0xe8)
xor b
bit 7,a
jp nz,send_ready
flow_wait_init:
push de
ld de,0
ld a,(0x4288)
ld (flow_start),a
flow_wait:
; Do not recurse into finish while sending cleanup.
ld a,(flow_cleanup)
or a
jp nz,flow_check_time
call checkbreak
flow_check_time:
ld a,(flow_start)
ld b,a
ld a,(0x4288)
sub b
cp 75
jp nc,flow_timeout
dec de
ld a,d
or e
jp z,flow_timeout
in a,(0xea)
bit 6,a
jp z,flow_wait
ld a,(cts_invert)
ld b,a
in a,(0xe8)
xor b
bit 7,a
jp z,flow_wait
pop de
send_ready:
ld a,c
out (0xeb),a
pop bc
ret
flow_timeout:
; Cannot deliver an abort if the receiver refuses data. Leave no
; partial success indication; bridge stall watchdog is the fallback.
xor a
ld (natural_end),a
ld (playing),a
ld hl,flow_timeout_msg
jp finish

bad:
ld hl,badmsg
finish:
    ld sp,(savedsp)
    push hl
ld a,1
ld (flow_cleanup),a
ld a,(playing)
or a
jp z,closefile
xor a
ld (playing),a
ld a,(return_flag)
or a
jp nz,clear_reset
ld a,(buffered)
or a
jp z,raw_panic
ld a,(natural_end)
or a
ld a,0xfc
jp z,buffer_finish
ld a,0xfa
buffer_finish:
push af
ld a,(buffered)
bit 7,a
jp nz,finish_legacy
pop af
cp 0xfc
jp z,finish_abort
ld a,0xf3
call frame_flush
jp closefile
finish_legacy:
pop af
finish_abort:
call send
jp closefile
clear_reset:
; FE purges queued music and restores RAW without changing instruments.
ld a,0xfe
call send
call reset_guard
jp closefile
reset_guard:
; 20 nominal LDOS ticks, bounded even if the timer stops.
ld a,(0x4288)
ld c,a
ld de,0
reset_wait:
ld a,(0x4288)
sub c
cp 20
ret nc
dec de
ld a,d
or e
jp nz,reset_wait
ret
raw_panic:
ld b,16
ld c,0xb0
panic_loop:
    ld a,c
    call send
ld a,64
call send
xor a
call send
ld a,c
call send
ld a,66
call send
xor a
call send
ld a,c
call send
ld a,67
call send
xor a
call send
ld a,c
call send
ld a,123
call send
xor a
call send
ld a,c
call send
ld a,120
call send
xor a
call send
    inc c
    djnz panic_loop
closefile:
; Natural EOF has already sent the final frame/legacy drain or RAW panic.
; Set browser return only AFTER those operations, so EOF is not an abort.
ld a,(natural_end)
or a
jp z,close_display
xor a
ld (natural_end),a
ld a,1
ld (return_flag),a
ld a,(buffered)
or a
jp z,close_display
; Give the bridge nominal buffered tail time before a new selection.
; No acknowledgment on this one-way link: this is a bounded guard.
call reset_guard
close_display:
call finish_display
; Preserve a BREAK arriving during CLEAR cleanup until we can honor it.
ld a,(return_flag)
or a
jp nz,close_for_browser
call clearbreak
close_for_browser:
call sd_close
pop hl
call print
ld a,(return_flag)
or a
jp z,exit_program
; finish restored savedsp, and the message push/pop is balanced.
; Reset song-local parser state, not the current directory path.
xor a
ld (return_flag),a
ld (running),a
ld (tx_status),a
ld (buffered),a
ld (natural_end),a
ld (highbaud),a
wait_clear_release:
    call checkbreak
    ld a,(0x3840)
    and 2
    jp nz,wait_clear_release
    ; Restore the FreHD I/O setup, retaining the current directory.
    in a,(0xff)
    ld (sd_saved_port),a
    or 0x10
    out (0xec),a
    ld a,1
    ld (sd_port_active),a
    call sd_reopen
    jp parse_header
exit_program:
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
; Fixed 64x16 display: 8 rows with two channel cells per row.
; Program numbers and bank values are requested zero-based MIDI values.
; Activity is peak Note On velocity since the last update, not polyphony.
init_display:
    ld hl,0x3c00
    ld bc,1024
    ld d,32
screen_clear:
    ld (hl),d
    inc hl
    dec bc
    ld a,b
    or c
    jp nz,screen_clear
    ld hl,0x3c00
    ld de,dash_title_file
    ld b,64
    call vcopy
    ld a,(init_mode)
    or a
    jp z,init_title_done
    ld de,dash_title_gm2
    cp 1
    jp nz,init_title_patch
    ld de,dash_title_gm1
init_title_patch:
    ld hl,15390
    ld b,9
    call vcopy
init_title_done:
    call dash_file_info
    ld hl,0x3c80
    ld de,dash_columns
    ld b,64
    call vcopy
    ld hl,0x3cc0
    ld de,channel_rows
    ld c,8
channel_labels:
    ld b,64
    call vcopy
    dec c
    jp nz,channel_labels
    call dash_settings
    ld hl,0x3fc0
    ld (0x4020),hl
    call clear_parts
    ; Invalid initial cache forces the first update, then redraw only changes.
    ld hl,part_draw_program
    ld b,48
    ld a,254
clear_draw_cache:
    ld (hl),a
    inc hl
    djnz clear_draw_cache
    ld a,(0x4288)
    ld (last_refresh),a
    ld a,1
    ld (display_on),a
    ret
; Static song/settings rows drawn once, before the playback clock starts.
; No per-note or tick-time display cost. Preserve original selected filename
; even when reading the generated /GMIDOUT.MID file.
dash_file_info:
    ld hl,0x3c40
    ld de,dash_file
    ld b,64
    call vcopy
    ; Find basename after final slash. Browser bounds full path and 8.3 name.
    ld hl,sd_file
    ld de,sd_file
dash_name_scan:
    ld a,(hl)
    or a
    jp z,dash_name_ready
    inc hl
    cp 47
    jp nz,dash_name_scan
    ld d,h
    ld e,l
    jp dash_name_scan
dash_name_ready:
    ld hl,0x3c46
    ld b,12
dash_name_copy:
    ld a,(de)
    or a
    jp z,dash_name_done
    ld (hl),a
    inc hl
    inc de
    djnz dash_name_copy
dash_name_done:
    ld a,(m_format)
    ld c,48
    add a,c
    ld (15451),a
    ; m_tracks is bounded 1..16; display two decimal digits.
    ld a,(m_tracks)
    ld b,48
    cp 10
    jp c,dash_track_units
    sub 10
    inc b
dash_track_units:
    ld c,48
    add a,c
    ld (15462),a
    ld a,b
    ld (15461),a
    ret
dash_settings:
    ld hl,0x3ec0
    ld de,dash_mode_template
    ld b,64
    call vcopy
    ld a,(dash_mode)
    ld (16069),a
    ; Mode pair indexes 0..3. Multiply by 16 for the short label.
    sub 50
    srl a
    ld l,a
    ld h,0
    add hl,hl
    add hl,hl
    add hl,hl
    add hl,hl
    ld de,dash_mode_labels
    add hl,de
    ld d,h
    ld e,l
    ld hl,16071
    ld b,15
    call vcopy
    ld a,(highbaud)
    or a
    jp z,dash_mode_hz
    ld hl,16093
    ld de,dash_19200
    ld b,5
    call vcopy
dash_mode_hz:
    ld a,(dash_mode)
    bit 0,a
    jp z,dash_mode_clock
    ld hl,16100
    ld (hl),51
    inc hl
    ld (hl),48
dash_mode_clock:
    ld a,(buffered)
    or a
    jp z,dash_mode_source
    bit 7,a
    jp nz,dash_mode_source
    ld hl,16112
    ld (hl),79
    inc hl
    ld (hl),78
    inc hl
    ld (hl),32
dash_mode_source:
    ld de,dash_sources
    ld a,(m_format)
    or a
    jp z,dash_source_ready
    ld de,dash_sources+64
    ld a,(m_disk)
    or a
    jp z,dash_source_ready
    ld de,dash_sources+128
dash_source_ready:
    ld hl,0x3f00
    ld b,64
    call vcopy
    ld hl,0x3f40
    ld de,dash_ppqn
    ld b,64
    call vcopy
    ; Five decimal PPQN digits (1..32767), bounded subtraction.
    ld hl,0x3f46
    ld (dash_num_dest),hl
    ld a,5
    ld (dash_num_count),a
    ld bc,dash_divisors
    ld hl,(division)
dash_dec_digit:
    push hl
    ld h,b
    ld l,c
    ld e,(hl)
    inc hl
    ld d,(hl)
    inc hl
    ld b,h
    ld c,l
    pop hl
    ld a,48
dash_dec_sub:
    or a
    sbc hl,de
    jp c,dash_dec_emit
    inc a
    jp dash_dec_sub
dash_dec_emit:
    add hl,de
    push hl
    ld hl,(dash_num_dest)
    ld (hl),a
    inc hl
    ld (dash_num_dest),hl
    pop hl
    ld a,(dash_num_count)
    dec a
    ld (dash_num_count),a
    jp nz,dash_dec_digit
    ld hl,0x3fc0
    ld de,flow_dash
    ld b,64
    call vcopy
    ld a,(cts_invert)
    or a
    jp z,flow_dash_done
    ld hl,0x3fc0+10
    ld de,flow_dash_low
    ld b,4
    call vcopy
flow_dash_done:
    ld hl,0x3f80
    ld de,dash_help
    ld b,64
    jp vcopy
clear_parts:
    ld hl,part_program
    ld b,32
    ld a,255
clear_part_values:
    ld (hl),a
    inc hl
    djnz clear_part_values
    ld hl,part_peak
    ld b,16
    xor a
clear_peaks:
    ld (hl),a
    inc hl
    djnz clear_peaks
    ret
vcopy:
ld a,(de)
ld (hl),a
inc hl
inc de
djnz vcopy
ret
; Update shadow state for all channels without touching the MIDI stream.
observe_two:
    ld a,(running)
    and 0xf0
    cp 0xc0
    ret nz
    ld de,part_program
    call part_addr
    ld a,(data1)
    ld (hl),a
    ret
observe_three:
    ld a,(running)
    and 0xf0
    cp 0x90
    jp z,observe_peak
    cp 0xb0
    ret nz
    ld a,(data1)
    or a
    ret nz
    ld de,part_bank
    call part_addr
    ld a,(data2)
    ld (hl),a
    ret
observe_peak:
    ld de,part_peak
    call part_addr
    ld a,(data2)
    cp (hl)
    ret c
    ld (hl),a
    ret
part_addr:
    ld a,(running)
    and 15
    ld l,a
    ld h,0
    add hl,de
    ret
refresh_notes:
    push hl
    ld hl,last_refresh
    ld a,(0x4288)
    sub (hl)
    pop hl
    cp 3
    ret c
    ld a,(0x4288)
    ld (last_refresh),a
render_parts:
    push bc
    push de
    push hl
    ld c,0
render_part_loop:
    push bc
    ; Address of channel's two-column row, plus program field offset.
    ld l,c
    ld h,0
    add hl,hl
    ld de,part_cells
    add hl,de
    ld e,(hl)
    inc hl
    ld d,(hl)
    ld (part_dest),de
    ld l,c
    ld h,0
    ld de,part_program
    add hl,de
    ld a,(hl)
    ld de,part_draw_program
    call draw_if_changed
    ld hl,(part_dest)
    ld de,8
    add hl,de
    ld (part_dest),hl
    ld l,c
    ld h,0
    ld de,part_bank
    add hl,de
    ld a,(hl)
    ld de,part_draw_bank
    call draw_if_changed
    ld hl,(part_dest)
    ld de,9
    add hl,de
    ld (part_dest),hl
    ld l,c
    ld h,0
    ld de,part_peak
    add hl,de
    ld a,(hl)
    ld (hl),0
    ld de,part_draw_peak
    call draw_if_changed
    pop bc
    inc c
    ld a,c
    cp 16
    jp nz,render_part_loop
    pop hl
    pop de
    pop bc
    ret
draw_if_changed:
    ; C=channel, DE=last drawn array, A=new value. No screen writes if same.
    ld l,c
    ld h,0
    add hl,de
    cp (hl)
    ret z
    ld (hl),a
draw_part_value:
    cp 255
    jp z,draw_unknown
    ld l,a
    ld h,0
    ld d,h
    ld e,l
    add hl,hl
    add hl,de
    ld de,program_digits
    add hl,de
    ld d,h
    ld e,l
    jp draw_value_copy
draw_unknown:
    ld de,unknown_digits
draw_value_copy:
    ld hl,(part_dest)
    ld b,3
    jp vcopy
finish_display:
    ld a,(display_on)
    or a
    ret z
    xor a
    ld (display_on),a
    call clear_parts
    call render_parts
    ld hl,0x3f80
    ld de,dash_ended
    ld b,64
    call vcopy
    ld hl,0x3fc0
    ld (0x4020),hl
    ret
header: db 77,84,104,100,0,0,0,6,0,0,0,1
tracktag: db 77,84,114,107
banner: db 13,"TRS-80 MODEL III PICOMIDI v1.1",13,"PICO 2 FLOW CONTROL REQUIRED",13,0
prompt: db 13,"F FILE / G GM1 / H GM2 (KEPT)",13,"6/7 PICO BURST 9600",13,"8/9 PICO BURST 19200 - MATCH UF2",13,"EVEN 25HZ / ODD 30HZ",13,"P: CTS POLARITY (DEFAULT HIGH)",13,"ENTER: PLAY MODE ",0
default_end: db 13,"CLEAR LIST / BREAK EXIT",13,0
playingmsg: db 13,"Playing MIDI...",13,0
finishedmsg: db 13,"End of MIDI file. Returning to file list.",13,0
stoppedmsg: db 13,"Playback stopped.",13,0
clearmsg: db 13,"Returning to file list.",13,0
badmsg: db 13,"Cannot read file or unsupported MIDI format.",13,0
uartmsg: db 13,"Serial UART not ready.",13,0
clear_uart_msg: db 13,"UART not ready - returning to file list.",13,0
dash_title_file: db "TRS-80 MODEL III PICO  V1.1 - FILE INIT                         "
dash_title_gm1: db "GM1 INIT "
dash_title_gm2: db "GM2 INIT "
init_mode: db 0
init_msg1: db 13,"GM1 startup selected. Choose 6-9.",13,0
init_msg2: db 13,"GM2 startup selected. Choose 6-9.",13,0
init_msgf: db 13,"File-controlled startup. Choose 6-9.",13,0
dash_file: db "FILE:              FORMAT:   TRACKS: 00                         "
dash_mode: db 50
dash_mode_template: db "MODE 2 RAW MIDI       RS-232 9600   25HZ  CLOCK OFF             "
dash_mode_labels:
db "RAW MIDI        "
db "NANO BUFFERED   "
db "PICO BURST      "
db "PICO FAST       "
dash_19200: db "19200"
dash_sources:
db "SOURCE: FREHD SD - NATIVE FORMAT 0                              "
db "SOURCE: RAM - CONVERTED FORMAT 1 TO 0                           "
db "SOURCE: FREHD /GMIDOUT.MID - CONVERTED FORMAT 1 TO 0            "
dash_ppqn: db "PPQN: 00000   MIDI OUT: 31250 BAUD   16 CHANNELS                "
dash_help: db "PLAYING - CLEAR: FILE LIST  BREAK: EXIT                         "
dash_ended: db "PLAYBACK ENDED - SEE STATUS BELOW                               "
dash_columns: db "CH   PRG     BANK     PEAK      CH   PRG     BANK     PEAK      "
dash_divisors: dw 10000,1000,100,10,1
dash_num_dest: dw 0
dash_num_count: db 0
unknown_digits: db "---"
channel_rows:
db "01   ---     ---      000       09   ---     ---      000       "
db "02   ---     ---      000       10   ---     ---      000       "
db "03   ---     ---      000       11   ---     ---      000       "
db "04   ---     ---      000       12   ---     ---      000       "
db "05   ---     ---      000       13   ---     ---      000       "
db "06   ---     ---      000       14   ---     ---      000       "
db "07   ---     ---      000       15   ---     ---      000       "
db "08   ---     ---      000       16   ---     ---      000       "
part_cells:
dw 0x3cc5,0x3d05,0x3d45,0x3d85,0x3dc5,0x3e05,0x3e45,0x3e85
dw 0x3ce5,0x3d25,0x3d65,0x3da5,0x3de5,0x3e25,0x3e65,0x3ea5
program_digits:
db 48,48,48,48,48,49,48,48,50,48,48,51,48,48,52,48,48,53,48,48,54,48,48,55,48,48,56,48,48,57,48,49,48,48,49,49,48,49,50,48,49,51,48,49,52,48,49,53
db 48,49,54,48,49,55,48,49,56,48,49,57,48,50,48,48,50,49,48,50,50,48,50,51,48,50,52,48,50,53,48,50,54,48,50,55,48,50,56,48,50,57,48,51,48,48,51,49
db 48,51,50,48,51,51,48,51,52,48,51,53,48,51,54,48,51,55,48,51,56,48,51,57,48,52,48,48,52,49,48,52,50,48,52,51,48,52,52,48,52,53,48,52,54,48,52,55
db 48,52,56,48,52,57,48,53,48,48,53,49,48,53,50,48,53,51,48,53,52,48,53,53,48,53,54,48,53,55,48,53,56,48,53,57,48,54,48,48,54,49,48,54,50,48,54,51
db 48,54,52,48,54,53,48,54,54,48,54,55,48,54,56,48,54,57,48,55,48,48,55,49,48,55,50,48,55,51,48,55,52,48,55,53,48,55,54,48,55,55,48,55,56,48,55,57
db 48,56,48,48,56,49,48,56,50,48,56,51,48,56,52,48,56,53,48,56,54,48,56,55,48,56,56,48,56,57,48,57,48,48,57,49,48,57,50,48,57,51,48,57,52,48,57,53
db 48,57,54,48,57,55,48,57,56,48,57,57,49,48,48,49,48,49,49,48,50,49,48,51,49,48,52,49,48,53,49,48,54,49,48,55,49,48,56,49,48,57,49,49,48,49,49,49
db 49,49,50,49,49,51,49,49,52,49,49,53,49,49,54,49,49,55,49,49,56,49,49,57,49,50,48,49,50,49,49,50,50,49,50,51,49,50,52,49,50,53,49,50,54,49,50,55
display_on: db 0
last_refresh: db 0
part_dest: dw 0
part_program: ds 16
part_bank: ds 16
part_peak: ds 16
part_draw_program: ds 16
part_draw_bank: ds 16
part_draw_peak: ds 16
tx_status: db 0
highbaud: db 0
frame_error: db 13,"Clock frame exceeds 127 MIDI bytes. Playback stopped.",13,0
flow_dash: db "CTS READY HIGH - HARDWARE FLOW CONTROL                          "
flow_dash_low: db "LOW "
cts_invert: db 0
flow_cleanup: db 0
flow_start: db 0
cts_highmsg: db 13,"CTS READY: E8 BIT 7 HIGH",13,0
cts_lowmsg: db 13,"CTS READY: E8 BIT 7 LOW",13,0
flow_timeout_msg: db 13,"CTS/UART TIMEOUT - CHECK PICO AND CABLE",13,0
pico_pending: db 0
frame_len: db 0
frame_ptr: dw 0
frame_data: ds 127
sxlen: db 0
sxdata: ds 128
buffered: db 0
natural_end: db 0
return_flag: db 0
savedsp: dw 0
opened: db 0
playing: db 0
running: db 0
remaining: dw 0,0
division: dw 0
threshold: dw 0,0
phase: dw 0,0
tempo: dw 0,0
tempo4: dw 0,0
tempo16: dw 0,0
tempo128: dw 0,0
target: db 0
data1: db 0
data2: db 0
metatype: db 0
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
sd_title: db "GMIDI - FREHD SD CARD",13,"DIRECTORY:",13,0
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

; ------------------------------------------------------------
; Format 1 -> full Format 0 image in RAM. Original track bytes
; are immutable, 10-byte descriptors store independent cursors,
; absolute 32-bit tick positions and running status. Stable tie
; order is source track order. Output uses explicit status.
; HIGH$ and saved stack cap both the input and output arenas.
; RAM mode never writes FreHD. SD mode uses create-new output. Bounds checked.
; ------------------------------------------------------------
m_convert:
ld (m_convsp),sp
; A=automatic RAM then SD; R=RAM only; S=SD only. No writes yet.
xor a
ld (m_disk),a
ld (m_auto),a
ld hl,m_menu
call print
m_mode_key:
call checkbreak
call 0x002b
cp 1
jp z,stop_playback
cp 13
jp z,m_auto_select
and 0xdf
cp 83
jp z,m_disk_begin
cp 82
jp z,m_ram_begin
cp 65
jp nz,m_mode_key
m_auto_select:
ld a,1
ld (m_auto),a
m_ram_begin:
ld hl,m_beginmsg
call print
ld hl,(0x4411)
ld (m_limit),hl
; The original LDOS stack may be below program RAM or near HIGH$.
ld hl,(savedsp)
ld de,m_ram_start
or a
sbc hl,de
jp c,m_limit_ready
ld hl,(savedsp)
ld de,512
or a
sbc hl,de
jp c,m_no_space
ld de,(m_limit)
or a
sbc hl,de
jp nc,m_limit_ready
add hl,de
ld (m_limit),hl
m_limit_ready:
ld hl,m_ram_start
ld de,(m_limit)
or a
sbc hl,de
jp nc,m_no_space
ld hl,m_ram_start
ld (m_input),hl
m_init_desc:
ld hl,m_desc
ld (m_curdesc),hl
ld a,(m_tracks)
ld (m_loadcount),a
ld (m_active),a
m_load_track:
call checkbreak
ld a,(m_disk)
or a
jp nz,m_disk_load_track
ld hl,tracktag
ld b,4
m_tag_loop:
call rawget
cp (hl)
jp nz,m_invalid
inc hl
djnz m_tag_loop
call rawget
or a
jp nz,m_no_space
call rawget
or a
jp nz,m_no_space
call rawget
ld b,a
call rawget
ld c,a
ld a,b
or c
jp z,m_invalid
ld hl,(m_input)
ld (m_ptr),hl
add hl,bc
jp c,m_no_space
ld (m_end),hl
ld de,(m_limit)
or a
sbc hl,de
jp nc,m_no_space
ld hl,(m_ptr)
m_load_bytes:
call rawget
ld (hl),a
inc hl
dec bc
ld a,b
or c
jp nz,m_load_bytes
ld (m_input),hl
m_init_track:
ld hl,0
ld (m_time),hl
ld (m_time+2),hl
xor a
ld (m_run),a
inc a
ld (m_live),a
call m_prime
call m_save_desc
ld hl,(m_curdesc)
ld de,10
add hl,de
ld (m_curdesc),hl
ld a,(m_loadcount)
dec a
ld (m_loadcount),a
jp nz,m_load_track
; Assemble actual MThd/MTrk header followed by merged track.
ld a,(m_disk)
or a
jp z,m_ram_output
call m_disk_create
ld hl,0
jp m_start_output
m_ram_output:
ld hl,(m_input)
m_start_output:
ld (m_outbase),hl
ld (m_out),hl
ld hl,header
ld b,12
m_header_copy:
ld a,(hl)
call m_write
inc hl
djnz m_header_copy
ld hl,(division)
ld a,h
call m_write
ld a,l
call m_write
ld hl,tracktag
ld b,4
m_tracktag_copy:
ld a,(hl)
call m_write
inc hl
djnz m_tracktag_copy
xor a
call m_write
call m_write
call m_write
call m_write
ld hl,(m_out)
ld (m_trackbase),hl
ld hl,0
ld (m_last),hl
ld (m_last+2),hl
m_merge:
call checkbreak
call m_choose
; Compute delta relative to previous output event, bounded by
; the existing playback parser's 16-bit VLQ limit.
ld hl,(m_time)
ld de,(m_last)
or a
sbc hl,de
push hl
ld hl,(m_time+2)
ld de,(m_last+2)
sbc hl,de
ld a,h
or l
jp nz,m_invalid
pop hl
call m_emit_vlq
ld hl,(m_time)
ld (m_last),hl
ld hl,(m_time+2)
ld (m_last+2),hl
call m_in
cp 0xff
jp z,m_meta
cp 0xf0
jp z,m_sys
cp 0xf7
jp z,m_sys
cp 0xf0
jp nc,m_invalid
bit 7,a
jp z,m_running
ld (m_run),a
call m_in
jp m_channel
m_running:
ld c,a
ld a,(m_run)
or a
jp z,m_invalid
ld a,c
m_channel:
bit 7,a
jp nz,m_invalid
ld c,a
ld a,(m_run)
call m_write
ld a,c
call m_write
ld a,(m_run)
and 0xe0
cp 0xc0
jp z,m_advance
call m_in
bit 7,a
jp nz,m_invalid
call m_write
jp m_advance
m_meta:
xor a
ld (m_run),a
call m_in
ld (m_meta_type),a
call m_vlq
ld a,(m_meta_type)
cp 0x2f
jp z,m_eot
cp 0x51
jp nz,m_meta_copy
ld a,h
or a
jp nz,m_invalid
ld a,l
cp 3
jp nz,m_invalid
m_meta_copy:
ld a,0xff
call m_write
ld a,(m_meta_type)
call m_write
jp m_copy_event
m_sys:
call m_write
xor a
ld (m_run),a
call m_vlq
m_copy_event:
call m_emit_vlq
ld b,h
ld c,l
m_payload:
ld a,b
or c
jp z,m_advance
call checkbreak
call m_in
call m_write
dec bc
jp m_payload
m_eot:
ld a,h
or l
jp nz,m_invalid
ld hl,(m_ptr)
ld de,(m_end)
or a
sbc hl,de
jp nz,m_invalid
xor a
ld (m_live),a
ld a,(m_active)
dec a
ld (m_active),a
; Preserve early track-end timestamps with harmless empty meta.
ld a,0xff
call m_write
ld a,(m_active)
or a
ld a,0x2f
jp z,m_final_eot
ld a,0x7f
m_final_eot:
call m_write
xor a
call m_write
call m_save_desc
ld a,(m_active)
or a
jp nz,m_merge
; Patch full 32-bit MTrk length, high 16 bits zero.
ld hl,(m_out)
ld de,(m_trackbase)
or a
sbc hl,de
ld (remaining),hl
ld de,0
ld (remaining+2),de
ld a,(m_disk)
or a
jp nz,m_disk_finish
ld b,h
ld c,l
ld hl,(m_outbase)
ld de,20
add hl,de
ld (hl),b
inc hl
ld (hl),c
ld hl,(m_trackbase)
ld (m_playptr),hl
ld hl,m_ramget
ld (rawget+1),hl
ld hl,m_done_msg
call print
ret
m_advance:
call m_prime
call m_save_desc
jp m_merge
m_prime:
call m_vlq
ld de,(m_time)
add hl,de
ld (m_time),hl
ld hl,(m_time+2)
ld de,0
adc hl,de
jp c,m_invalid
ld (m_time+2),hl
ret
; Choose earliest next event, preserving track-order ties.
m_choose:
ld hl,0
ld (m_best),hl
ld hl,m_desc
ld (m_scan),hl
ld a,(m_tracks)
ld (m_scan_count),a
m_scan_loop:
ld hl,(m_scan)
ld (m_curdesc),hl
call m_load_desc
ld a,(m_live)
or a
jp z,m_scan_next
ld hl,(m_best)
ld a,h
or l
jp z,m_new_best
ld hl,(m_time+2)
ld de,(m_besttime+2)
or a
sbc hl,de
jp c,m_new_best
jp nz,m_scan_next
ld hl,(m_time)
ld de,(m_besttime)
or a
sbc hl,de
jp nc,m_scan_next
m_new_best:
ld hl,(m_curdesc)
ld (m_best),hl
ld hl,(m_time)
ld (m_besttime),hl
ld hl,(m_time+2)
ld (m_besttime+2),hl
m_scan_next:
ld hl,(m_scan)
ld de,10
add hl,de
ld (m_scan),hl
ld a,(m_scan_count)
dec a
ld (m_scan_count),a
jp nz,m_scan_loop
ld hl,(m_best)
ld a,h
or l
jp z,m_invalid
ld (m_curdesc),hl
jp m_load_desc
m_load_desc:
ld hl,(m_curdesc)
ld de,m_ptr
jp m_copy_desc
m_save_desc:
ld hl,m_ptr
ld de,(m_curdesc)
m_copy_desc:
ld b,10
m_copy_desc_loop:
ld a,(hl)
ld (de),a
inc hl
inc de
djnz m_copy_desc_loop
ret
; Read one byte from selected track, preserving all registers
; except A/flags. Track boundary is exclusive.
m_in:
ld a,(m_disk)
or a
jp nz,m_disk_in
push hl
push de
ld hl,(m_ptr)
ld de,(m_end)
or a
sbc hl,de
jp nc,m_invalid
add hl,de
ld a,(hl)
inc hl
ld (m_ptr),hl
pop de
pop hl
ret
; Same bounded VLQ decoding as the existing player.
m_vlq:
call m_in
ld l,a
ld h,0
bit 7,a
ret z
and 0x7f
ld l,a
ld b,2
m_vlq_loop:
call m_in
ld c,a
add hl,hl
jp c,m_invalid
add hl,hl
jp c,m_invalid
add hl,hl
jp c,m_invalid
add hl,hl
jp c,m_invalid
add hl,hl
jp c,m_invalid
add hl,hl
jp c,m_invalid
add hl,hl
jp c,m_invalid
and 0x7f
or l
ld l,a
bit 7,c
ret z
djnz m_vlq_loop
jp m_invalid
; Canonical VLQ 0..65535, preserve HL and BC.
m_emit_vlq:
push bc
ld a,h
cp 64
jp c,m_vlq_middle_test
srl a
srl a
srl a
srl a
srl a
srl a
or 128
call m_write
jp m_vlq_middle
m_vlq_middle_test:
ld a,h
or a
jp nz,m_vlq_middle
bit 7,l
jp z,m_vlq_low
m_vlq_middle:
ld a,h
add a,a
and 127
ld c,a
bit 7,l
jp z,m_vlq_middle_out
inc c
m_vlq_middle_out:
ld a,c
or 128
call m_write
m_vlq_low:
ld a,l
and 127
call m_write
pop bc
ret
m_write:
ld (m_byte),a
push af
ld a,(m_disk)
or a
jp nz,m_disk_write
push hl
push de
ld hl,(m_out)
ld de,(m_limit)
or a
sbc hl,de
jp nc,m_no_space
add hl,de
pop de
pop hl
pop af
; Preserve A and all register pairs; separate memory store.
push hl
ld hl,(m_out)
ld (hl),a
inc hl
ld (m_out),hl
pop hl
ret
m_ramget:
; get polls on each low-byte borrow; next_event polls each event.
push hl
ld hl,(m_playptr)
ld a,(hl)
inc hl
ld (m_playptr),hl
pop hl
ret
m_no_space:
ld a,(m_disk)
or a
jp nz,m_disk_limit
ld a,(m_auto)
or a
jp z,m_ram_fail
; User must explicitly approve creation, never overwrite a file.
ld hl,m_fallback_msg
call print
m_fallback_key:
call checkbreak
call 0x002b
cp 1
jp z,stop_playback
and 0xdf
cp 83
jp z,m_disk_begin
jp m_fallback_key
m_ram_fail:
ld hl,m_space_msg
jp finish
m_invalid:
ld hl,m_bad_msg
jp finish
m_beginmsg: db 13,"Format 1: merging tracks in RAM...",13,0
m_done_msg: db "Format 0 ready.",13,0
m_space_msg: db 13,"Format 1 too large for RAM. Select SD conversion next time.",13,0
m_bad_msg: db 13,"Invalid or unsupported Format 1 event.",13,0
m_format: db 0
m_tracks: db 0
m_loadcount: db 0
m_active: db 0
m_scan_count: db 0
m_meta_type: db 0
m_limit: dw 0
m_input: dw 0
m_outbase: dw 0
m_out: dw 0
m_trackbase: dw 0
m_playptr: dw 0
m_last: dw 0,0
m_best: dw 0
m_besttime: dw 0,0
m_scan: dw 0
m_curdesc: dw 0
m_ptr: dw 0
m_end: dw 0
m_time: dw 0,0
m_run: db 0
m_live: db 0
m_desc: ds 160

; Disk-backed conversion, FreHD v1 auxiliary file API.
; One open handle only. 16-bit file offsets, 32-bit absolute ticks.
; Source cache and output buffer are separate. Create-new protects
; all existing files, even if the selected source is GMIDOUT.MID.
; Reference: Frederic Vecoven, FreHDv1 trs_extra.c and export2.z80.
m_disk_begin:
; RAM fallback may arrive from deep parser/writer calls.
ld sp,(m_convsp)
ld a,1
ld (m_disk),a
ld hl,(m_filesize+2)
ld a,h
or l
jp nz,m_disk_limit
ld hl,(m_filesize)
ld de,14
or a
sbc hl,de
jp c,m_invalid
ld hl,14
ld (m_input),hl
xor a
ld (m_cachevalid),a
ld (m_outcount),a
ld hl,0
ld (m_written),hl
ld hl,m_disk_msg
call print
jp m_init_desc
m_disk_load_track:
; Read each chunk header using the file-offset reader. Skip to the
; next chunk by its checked length; only the first delta is primed.
ld hl,(m_input)
ld (m_ptr),hl
ld hl,(m_filesize)
ld (m_end),hl
ld hl,tracktag
ld b,4
m_disk_tag:
call m_in
cp (hl)
jp nz,m_invalid
inc hl
djnz m_disk_tag
call m_in
or a
jp nz,m_disk_limit
call m_in
or a
jp nz,m_disk_limit
call m_in
ld b,a
call m_in
ld c,a
ld a,b
or c
jp z,m_invalid
ld hl,(m_ptr)
add hl,bc
jp c,m_disk_limit
ld (m_end),hl
ld (m_input),hl
ld de,(m_filesize)
or a
sbc hl,de
jp c,m_init_track
jp z,m_init_track
jp m_invalid
m_disk_in:
push bc
push de
push hl
ld hl,(m_ptr)
ld de,(m_end)
or a
sbc hl,de
jp nc,m_invalid
ld a,(m_cachevalid)
or a
jp z,m_cache_refill
ld hl,(m_ptr)
ld de,(m_cachebase)
or a
sbc hl,de
jp c,m_cache_refill
ld a,h
or a
jp nz,m_cache_refill
ld a,(m_cachelen)
cp l
jp c,m_cache_refill
jp z,m_cache_refill
jp m_cache_hit
m_cache_refill:
call checkbreak
ld hl,(m_ptr)
ld (m_cachebase),hl
call m_seek
ld a,255
out (0xc3),a
ld a,4
out (0xc4),a
call sd_require
and 8
jp z,m_invalid
in a,(0xc3)
or a
jp z,m_invalid
ld (m_cachelen),a
ld b,a
ld c,0xc2
ld hl,m_cache
inir
ld a,1
ld (m_cachevalid),a
ld hl,0
m_cache_hit:
ld de,m_cache
add hl,de
ld a,(hl)
ld hl,(m_ptr)
inc hl
ld (m_ptr),hl
pop hl
pop de
pop bc
ret
m_disk_write:
; AF was saved by m_write. Preserve registers exactly as RAM sink.
pop af
push af
push bc
push de
push hl
ld hl,(m_out)
ld a,h
and l
cp 255
jp z,m_disk_limit
ld a,(m_outcount)
ld e,a
ld d,0
ld hl,m_outbuf
add hl,de
; Original byte was saved before sink dispatch.
ld a,(m_byte)
ld (hl),a
ld hl,(m_out)
inc hl
ld (m_out),hl
ld a,(m_outcount)
inc a
ld (m_outcount),a
cp 255
jp nz,m_disk_write_done
call m_disk_flush
m_disk_write_done:
pop hl
pop de
pop bc
pop af
ret
m_disk_create:
; Validate source track headers before opening a new output file.
; CREATE_NEW|WRITE=06h refuses existing names.
call m_switch_close
ld hl,m_outname
ld a,6
call m_open
call m_switch_close
ld hl,sd_file
ld a,1
call m_open
ret
m_disk_flush:
ld a,(m_outcount)
or a
ret z
call checkbreak
call m_switch_close
ld hl,m_outname
ld a,2
call m_open
ld hl,(m_written)
call m_seek
ld a,(m_outcount)
ld b,a
ld hl,m_outbuf
call m_send_block
ld hl,(m_out)
ld (m_written),hl
xor a
ld (m_outcount),a
call m_switch_close
ld hl,sd_file
ld a,1
call m_open
ret
m_disk_finish:
call m_disk_flush
call checkbreak
call m_switch_close
ld hl,m_outname
ld a,2
call m_open
ld hl,20
call m_seek
ld hl,(remaining)
ld a,h
ld (m_patch),a
ld a,l
ld (m_patch+1),a
ld hl,m_patch
ld b,2
call m_send_block
call m_switch_close
ld hl,m_outname
ld a,1
call m_open
ld hl,22
call m_seek
xor a
ld (sd_avail),a
ld hl,sd_rawget
ld (rawget+1),hl
ld hl,m_disk_done
call print
ret
m_switch_close:
ld a,(opened)
or a
ret z
ld a,6
out (0xc4),a
call sd_require
xor a
ld (opened),a
ld (sd_avail),a
ret
; OPEN with NUL-terminated FAT path in HL and FatFS mode in A.
; Command then size follows upstream EXPORT2. Only one file handle.
m_open:
ld (m_openflag),a
push hl
call sd_strlen
inc a
inc a
ld b,a
ld a,3
out (0xc4),a
call sd_require
ld a,b
out (0xc3),a
ld a,(m_openflag)
out (0xc2),a
dec b
pop hl
m_open_path:
ld a,(hl)
out (0xc2),a
inc hl
djnz m_open_path
call sd_wait
jp c,m_open_fail
ld a,1
ld (opened),a
in a,(0xc3)
cp 4
jp z,m_open_reply
cp 8
jp nz,sd_error
m_open_reply:
ld b,a
ld c,0xc2
ld hl,sector
inir
xor a
ld (sd_avail),a
ret
m_open_fail:
ld hl,m_open_error
jp finish
; SEEK 0Bh, little-endian DWORD. Here offsets are capped at 65535.
m_seek:
push hl
ld a,11
out (0xc4),a
call sd_require
ld a,4
out (0xc3),a
pop hl
ld a,l
out (0xc2),a
ld a,h
out (0xc2),a
xor a
out (0xc2),a
out (0xc2),a
call sd_require
ret
; WRITE 05h, issue command then size and data, as in EXPORT2.
m_send_block:
push hl
ld a,5
out (0xc4),a
call sd_require
ld a,b
out (0xc3),a
pop hl
m_send_loop:
ld a,(hl)
out (0xc2),a
inc hl
djnz m_send_loop
call sd_require
ret
m_disk_limit:
ld hl,m_disk_limit_msg
jp finish
m_menu: db 13,"Format 1: ENTER/A AUTO  R RAM  S SD (NEW /GMIDOUT.MID)",13,0
m_fallback_msg: db 13,"RAM full. S creates /GMIDOUT.MID, CLEAR cancels.",13,0
m_disk_msg: db 13,"Merging to new /GMIDOUT.MID. Existing files protected.",13,0
m_disk_done: db "Format 0 saved. Playing /GMIDOUT.MID.",13,0
m_disk_limit_msg: db 13,"SD conversion limited to 65535 bytes input/output.",13,0
m_open_error: db 13,"Cannot open SD file. GMIDOUT.MID may already exist.",13,0
m_outname: db "/GMIDOUT.MID",0
m_convsp: dw 0
m_disk: db 0
m_auto: db 0
m_filesize: dw 0,0
m_cachevalid: db 0
m_cachelen: db 0
m_cachebase: dw 0
m_cache: ds 255
m_outcount: db 0
m_outbuf: ds 255
m_written: dw 0
m_patch: ds 2
m_openflag: db 0
m_byte: db 0
m_ram_start:
