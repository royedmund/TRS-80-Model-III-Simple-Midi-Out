#!/usr/bin/env python3
"""Generate Pico-specific assembly from the maintained GMIDI v0.9 source.
Each exact anchor is checked; regenerate and test after changing base source.
"""
from pathlib import Path
root = Path(__file__).resolve().parent
source = (root.parent / 'Shared' / 'GMIDI.ASM').read_text(encoding='utf-8')
changes = [
    ("; GMIDI v0.9 - universal MIDI 1.0 player for Model III RS-232.", "; PICOMIDI v1.0 - Pico 2 burst transport, derived from GMIDI v0.9."),
    ("ld a,50\nld (dash_mode),a", "ld a,54\nld (dash_mode),a"),
    ("cp 50\njp c,ask_letter\ncp 58", "cp 54\njp c,ask_letter\ncp 58"),
    ("    cp 52\n    jp z,buf25\ncp 53\njp z,buf30\ncp 50\njp z,hz25\ncp 51\njp z,hz30\n", ""),
    ("ld a,b\nor c\nret z\ncall checkbreak\nld a,b", "ld a,b\nor c\njp z,pico_flush_wait\ncall checkbreak\nld a,b"),
    ("ld (phase),hl\ncall wait_tick\njp phase_compare", "ld (phase),hl\ncall pico_queue_tick\njp phase_compare"),
    ("wait_tick:\n; Send the completed clock group ahead of the next tick wait.\ncall frame_tick\nld a,(target)", "; A bounded burst contains one pending MIDI group and up to seven\n; subsequent silent intervals (or eight if no pending MIDI).\n; Send all known intervals BEFORE pacing locally. No unbounded lookahead:\n; the existing LDOS timer, keyboard checks and dashboard remain active.\npico_queue_tick:\nld a,(pico_pending)\ninc a\nld (pico_pending),a\ncp 8\nret c\npico_flush_wait:\nld a,(pico_pending)\nor a\nret z\ncall checkbreak\nld a,(frame_len)\nor a\njp z,pico_empty_batch\ncall frame_tick\nld a,(pico_pending)\ndec a\njp z,pico_wait_batch\njp pico_run\npico_empty_batch:\nld a,(pico_pending)\npico_run:\npush af\nld a,0xf4\ncall send\npop af\ncall send\npico_wait_batch:\ncall wait_clock\nld a,(pico_pending)\ndec a\nld (pico_pending),a\njp nz,pico_wait_batch\nret\nwait_tick:\n; Explicit receiver reset gap retains immediate single-frame pacing.\ncall frame_tick\nwait_clock:\nld a,(target)"),
    ("ld (frame_len),a\nld hl,frame_data\nld (frame_ptr),hl\nld a,(buffered)", "ld (frame_len),a\nld (pico_pending),a\nld hl,frame_data\nld (frame_ptr),hl\nld a,(buffered)"),
    ("ld a,0xf6\ncall send\nld a,(buffered)\ncall send", "ld a,0xf6\ncall send\nld a,(buffered)\nld c,64\nadd a,c\ncall send"),
    ("frame_len: db 0\n", "pico_pending: db 0\nframe_len: db 0\n"),
    ("banner: db 13,\"TRS-80 MODEL III GMIDI v0.9  \",13,\"CLEAR: file list  BREAK: exit\",13,0", "banner: db 13,\"TRS-80 MODEL III PICOMIDI v1.0\",13,\"PICO 2 BURST FIRMWARE REQUIRED\",13,0"),
    ("prompt: db 13,\"F FILE / G GM1 / H GM2 (KEPT)\",13,\"2/3 RAW  4/5 BUFFER  6/7 CLOCK (9600)\",13,\"8/9 CLOCK 19200 - MATCH NANO\",13,\"EVEN 25HZ / ODD 30HZ\",13,\"ENTER: PLAY MODE \",0", "prompt: db 13,\"F FILE / G GM1 / H GM2 (KEPT)\",13,\"6/7 PICO BURST 9600\",13,\"8/9 PICO BURST 19200 - MATCH UF2\",13,\"EVEN 25HZ / ODD 30HZ\",13,\"ENTER: PLAY MODE \",0"),
    ("Choose 2-9.", "Choose 6-9."),
    ("Choose 2-9.", "Choose 6-9."),
    ("Choose 2-9.", "Choose 6-9."),
    ("dash_title_file: db \"TRS-80 MODEL III GMIDI V0.9 - FILE INIT                         \"", "dash_title_file: db \"TRS-80 MODEL III PICO  V1.0 - FILE INIT                         \""),
    ("db \"FRAMED CLOCK    \"\ndb \"FAST CLOCK      \"", "db \"PICO BURST      \"\ndb \"PICO FAST       \""),
]
for old,new in changes:
    if old not in source:
        raise SystemExit('PICOMIDI source anchor missing: '+old[:100])
    source = source.replace(old,new,1)
flow_changes = [
    ("PICOMIDI v1.0 - Pico 2 burst transport", "PICOMIDI v1.1 - Pico 2 burst transport with CTS"),
    ("PICOMIDI v1.0\",13,\"PICO 2 BURST FIRMWARE REQUIRED", "PICOMIDI v1.1\",13,\"PICO 2 FLOW CONTROL REQUIRED"),
    ("PICO  V1.0 - FILE INIT", "PICO  V1.1 - FILE INIT"),
    ("playback_prompt:\n; Keep", "playback_prompt:\nxor a\nld (flow_cleanup),a\n; Keep"),
    ("cp 70\njp z,select_file\njp ask", "cp 70\njp z,select_file\ncp 80\njp z,cts_toggle\njp ask\ncts_toggle:\nld a,(cts_invert)\nxor 128\nld (cts_invert),a\nld hl,cts_highmsg\nor a\njp z,show_selection\nld hl,cts_lowmsg\njp show_selection"),
    ("13,\"EVEN 25HZ / ODD 30HZ\",13,\"ENTER: PLAY MODE \"", "13,\"EVEN 25HZ / ODD 30HZ\",13,\"P: CTS POLARITY (DEFAULT HIGH)\",13,\"ENTER: PLAY MODE \""),
    ("send:\npush bc\nld c,a\nld b,0\nsend_poll:\nin a,(0xea)\nbit 6,a\njp nz,send_ready\ndjnz send_poll\n; A failed send must not be mistaken for successful EOF.\nxor a\nld (natural_end),a\n; Preserve browser return even if UART cleanup fails.\nld a,(return_flag)\nor a\njp nz,clear_uart_timeout\nxor a\nld (playing),a\nld hl,uartmsg\njp finish\nclear_uart_timeout:\nxor a\nld (playing),a\nld hl,clear_uart_msg\njp finish\nsend_ready:\nld a,c\nout (0xeb),a\npop bc\nret", "send:\n; CTS is read-only E8 bit 7; EA bit 6 is UART holding register empty.\n; Fast path polls both before each byte. Never bypass CTS on abort/reset.\npush bc\nld c,a\nin a,(0xea)\nbit 6,a\njp z,flow_wait_init\nld a,(cts_invert)\nld b,a\nin a,(0xe8)\nxor b\nbit 7,a\njp nz,send_ready\nflow_wait_init:\npush de\nld de,0\nld a,(0x4288)\nld (flow_start),a\nflow_wait:\n; Do not recurse into finish while sending cleanup.\nld a,(flow_cleanup)\nor a\njp nz,flow_check_time\ncall checkbreak\nflow_check_time:\nld a,(flow_start)\nld b,a\nld a,(0x4288)\nsub b\ncp 75\njp nc,flow_timeout\ndec de\nld a,d\nor e\njp z,flow_timeout\nin a,(0xea)\nbit 6,a\njp z,flow_wait\nld a,(cts_invert)\nld b,a\nin a,(0xe8)\nxor b\nbit 7,a\njp z,flow_wait\npop de\nsend_ready:\nld a,c\nout (0xeb),a\npop bc\nret\nflow_timeout:\n; Cannot deliver an abort if the receiver refuses data. Leave no\n; partial success indication; bridge stall watchdog is the fallback.\nxor a\nld (natural_end),a\nld (playing),a\nld hl,flow_timeout_msg\njp finish\n"),
    ("finish:\n    ld sp,(savedsp)\n    push hl", "finish:\n    ld sp,(savedsp)\n    push hl\nld a,1\nld (flow_cleanup),a"),
    ("pico_pending: db 0", "cts_invert: db 0\nflow_cleanup: db 0\nflow_start: db 0\ncts_highmsg: db 13,\"CTS READY: E8 BIT 7 HIGH\",13,0\ncts_lowmsg: db 13,\"CTS READY: E8 BIT 7 LOW\",13,0\nflow_timeout_msg: db 13,\"CTS/UART TIMEOUT - CHECK PICO AND CABLE\",13,0\npico_pending: db 0"),
    ("    ld hl,0x3f80\n    ld de,dash_help\n    ld b,64\n    jp vcopy", "    ld hl,0x3fc0\n    ld de,flow_dash\n    ld b,64\n    call vcopy\n    ld a,(cts_invert)\n    or a\n    jp z,flow_dash_done\n    ld hl,0x3fc0+10\n    ld de,flow_dash_low\n    ld b,4\n    call vcopy\nflow_dash_done:\n    ld hl,0x3f80\n    ld de,dash_help\n    ld b,64\n    jp vcopy"),
    ("cts_invert: db 0", "flow_dash: db \"CTS READY HIGH - HARDWARE FLOW CONTROL                          \"\nflow_dash_low: db \"LOW \"\ncts_invert: db 0"),
]
for old,new in flow_changes:
    if old not in source:
        raise SystemExit('PICOMIDI flow anchor missing: '+old[:100])
    source = source.replace(old,new,1)
(root/'PICOMIDI.ASM').write_text(source,encoding='utf-8')
