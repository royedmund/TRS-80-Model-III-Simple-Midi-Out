#!/usr/bin/env python3
"""Generate CTS-only Nano player from frozen-compatible GMIDI source."""
from pathlib import Path
root=Path(__file__).resolve().parent
source=(root.parent / 'Shared' / 'GMIDI.ASM').read_text(encoding='utf-8')
changes=[
    ("; GMIDI v0.9 - universal MIDI 1.0 player for Model III RS-232.", "; NANOMIDI v1.0 - framed Nano playback with CTS flow control."),
    ("ld a,50\nld (dash_mode),a", "ld a,54\nld (dash_mode),a"),
    ("playback_prompt:\n; Keep", "playback_prompt:\nxor a\nld (flow_cleanup),a\n; Keep"),
    ("cp 50\njp c,ask_letter", "cp 54\njp c,ask_letter"),
    ("cp 70\njp z,select_file\njp ask", "cp 70\njp z,select_file\ncp 80\njp z,cts_toggle\njp ask\ncts_toggle:\nld a,(cts_invert)\nxor 128\nld (cts_invert),a\nld hl,cts_highmsg\nor a\njp z,show_selection\nld hl,cts_lowmsg\njp show_selection"),
    ("    cp 52\n    jp z,buf25\ncp 53\njp z,buf30\ncp 50\njp z,hz25\ncp 51\njp z,hz30\n", ""),
    ("buf25:\nld a,0xfd ; fast Nano START 25 Hz\nld (buffered),a\njp hz25\nbuf30:\nld a,0xf9 ; fast Nano START 30 Hz\nld (buffered),a\njp hz30\n", ""),
    ("    ; In raw mode resynchronise to the actual clock before the gap.\n    ; In buffered mode schedule the gap using the transmitted tick tokens.\n    ld a,(buffered)\n    or a\n    jp nz,sxgap\n    ld a,(0x4288)\n    ld (target),a\n", ""),
    ("sxgap:\n", ""),
    ("start_buffer:\n; Restore direct sender for every new song (including CLEAR to raw).\n; Patch only the JP operand in writable Model III RAM, no extra per-byte\n; dispatch in the existing raw/legacy paths.\nld hl,send\nld (send_midi+1),hl\nxor a\nld (frame_len),a\nld hl,frame_data\nld (frame_ptr),hl\nld a,(buffered)\nor a\nret z\nbit 7,a\njp nz,legacy_start\nld a,0xf6\ncall send\nld a,(buffered)\ncall send\nld hl,frame_midi\nld (send_midi+1),hl\nret\nlegacy_start:\njp send\nbuffer_tick:\nld a,(buffered)\nor a\nret z\nbit 7,a\nret z\nld a,0xf8\njp send\n", "start_buffer:\nxor a\nld (frame_len),a\nld hl,frame_data\nld (frame_ptr),hl\nld a,0xf6\ncall send\nld a,(buffered)\njp send\n"),
    ("clock_tempo:\nld a,(buffered)\nor a\nret z\nbit 7,a\nret nz\n", "clock_tempo:\n"),
    ("frame_tick:\nld a,(buffered)\nor a\nret z\nbit 7,a\nret nz\n", "frame_tick:\n"),
    ("send_midi:\njp send\n", "send_midi:\njp frame_midi\n"),
    ("    call buffer_tick\n", ""),
    ("send:\npush bc\nld c,a\nld b,0\nsend_poll:\nin a,(0xea)\nbit 6,a\njp nz,send_ready\ndjnz send_poll\n; A failed send must not be mistaken for successful EOF.\nxor a\nld (natural_end),a\n; Preserve browser return even if UART cleanup fails.\nld a,(return_flag)\nor a\njp nz,clear_uart_timeout\nxor a\nld (playing),a\nld hl,uartmsg\njp finish\nclear_uart_timeout:\nxor a\nld (playing),a\nld hl,clear_uart_msg\njp finish\nsend_ready:\nld a,c\nout (0xeb),a\npop bc\nret\n", "send:\n; E8 bit 7 CTS, EA bit 6 TX ready. Never bypass CTS.\npush bc\nld c,a\nld a,(cts_invert)\nld b,a\nin a,(0xea)\nbit 6,a\njp z,flow_slow\nin a,(0xe8)\nxor b\nbit 7,a\njp nz,send_ready\nflow_slow:\npush de\nld de,0\nld a,(0x4288)\nld (flow_start),a\nflow_wait:\nld a,(flow_cleanup)\nor a\njp nz,flow_check\ncall checkbreak\nflow_check:\nld a,(flow_start)\nld b,a\nld a,(0x4288)\nsub b\ncp 100\njp nc,flow_timeout\ndec de\nld a,d\nor e\njp z,flow_timeout\nin a,(0xea)\nbit 6,a\njp z,flow_wait\nld a,(cts_invert)\nld b,a\nin a,(0xe8)\nxor b\nbit 7,a\njp z,flow_wait\npop de\nsend_ready:\nld a,c\nout (0xeb),a\npop bc\nret\nflow_timeout:\nxor a\nld (natural_end),a\nld (playing),a\nld hl,flow_timeout_msg\njp finish\n"),
    ("finish:\n    ld sp,(savedsp)\n    push hl", "finish:\n    ld sp,(savedsp)\n    push hl\nld a,1\nld (flow_cleanup),a"),
    ("ld a,(buffered)\nor a\njp z,raw_panic\nld a,(natural_end)\nor a\nld a,0xfc\njp z,buffer_finish\nld a,0xfa\nbuffer_finish:\npush af\nld a,(buffered)\nbit 7,a\njp nz,finish_legacy\npop af\ncp 0xfc\njp z,finish_abort\nld a,0xf3\ncall frame_flush\njp closefile\nfinish_legacy:\npop af\n", "ld a,(natural_end)\nor a\nld a,0xfc\njp z,finish_abort\nld a,0xf3\ncall frame_flush\njp closefile\n"),
    ("raw_panic:\nld b,16\nld c,0xb0\npanic_loop:\n    ld a,c\n    call send\nld a,64\ncall send\nxor a\ncall send\nld a,c\ncall send\nld a,66\ncall send\nxor a\ncall send\nld a,c\ncall send\nld a,67\ncall send\nxor a\ncall send\nld a,c\ncall send\nld a,123\ncall send\nxor a\ncall send\nld a,c\ncall send\nld a,120\ncall send\nxor a\ncall send\n    inc c\n    djnz panic_loop\n", ""),
    ("ld a,(buffered)\nor a\njp z,close_display\n", ""),
    ("    sub 50\n    srl a", "    sub 54\n    srl a"),
    ("dash_mode_clock:\n    ld a,(buffered)\n    or a\n    jp z,dash_mode_source\n    bit 7,a\n    jp nz,dash_mode_source\n    ld hl,16112\n    ld (hl),79\n    inc hl\n    ld (hl),78\n    inc hl\n    ld (hl),32\n", "dash_mode_clock:\n"),
    ("dash_mode_template: db \"MODE 2 RAW MIDI       RS-232 9600   25HZ  CLOCK OFF             \"", "dash_mode_template: db \"MODE 6 FRAMED CLOCK   RS-232 9600   25HZ  CLOCK ON              \""),
    ("db \"RAW MIDI        \"\ndb \"NANO BUFFERED   \"\n", ""),
    ("banner: db 13,\"TRS-80 MODEL III GMIDI v0.9  \",13,\"CLEAR: file list  BREAK: exit\",13,0", "banner: db 13,\"TRS-80 MODEL III NANOMIDI v1.0\",13,\"NANO V0.6 CTS FIRMWARE REQUIRED\",13,0"),
    ("prompt: db 13,\"F FILE / G GM1 / H GM2 (KEPT)\",13,\"2/3 RAW  4/5 BUFFER  6/7 CLOCK (9600)\",13,\"8/9 CLOCK 19200 - MATCH NANO\",13,\"EVEN 25HZ / ODD 30HZ\",13,\"ENTER: PLAY MODE \",0", "prompt: db 13,\"F FILE / G GM1 / H GM2 (KEPT)\",13,\"6/7 CLOCK 9600   8/9 CLOCK 19200\",13,\"EVEN 25HZ / ODD 30HZ  P CTS POLARITY\",13,\"ENTER: PLAY MODE \",0"),
    ("Choose 2-9.", "Choose 6-9."),
    ("Choose 2-9.", "Choose 6-9."),
    ("Choose 2-9.", "Choose 6-9."),
    ("dash_title_file: db \"TRS-80 MODEL III GMIDI V0.9 - FILE INIT                         \"", "dash_title_file: db \"TRS-80 MODEL III NANO  V1.0 - FILE INIT                         \""),
    ("dash_mode: db 50", "dash_mode: db 54"),
    ("uartmsg: db 13,\"Serial UART not ready.\",13,0\nclear_uart_msg: db 13,\"UART not ready - returning to file list.\",13,0", "cts_invert: db 0\nflow_cleanup: db 0\nflow_start: db 0\ncts_highmsg: db 13,\"CTS READY HIGH\",13,0\ncts_lowmsg: db 13,\"CTS READY LOW\",13,0\nflow_timeout_msg: db 13,\"CTS/UART TIMEOUT - CHECK NANO\",13,0"),
    ("ld a,(highbaud)\nor a\nld a,0xee", "ld a,(highbaud)\nor a\nld a,0xee"),
]
for old,new in changes:
    if old not in source:
        raise SystemExit('Nano source anchor missing: '+old[:100])
    source=source.replace(old,new,1)
(root/'NANOMIDI.ASM').write_text(source,encoding='utf-8')
