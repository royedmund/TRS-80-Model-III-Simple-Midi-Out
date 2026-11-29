#!/usr/bin/env python3
"""Generate Pico-specific assembly from the maintained GMIDI v0.9 source.
Each exact anchor is checked; regenerate and test after changing base source.
"""
from pathlib import Path
root = Path(__file__).resolve().parent
source = (root / 'GMIDI.ASM').read_text(encoding='utf-8')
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
(root/'PICOMIDI.ASM').write_text(source,encoding='utf-8')
