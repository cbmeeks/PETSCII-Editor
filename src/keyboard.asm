// ---------------------------------------------------------------
// Keyboard: own matrix scanner with full key rollover.
//
// The KERNAL scanner reports only one key per scan (the last one
// pressed in matrix order), so during fast typing a new key can be
// ignored until the previous one is released, and keys then arrive
// in bursts. This scanner reads all 64 keys every frame, queues every
// newly pressed key as PETSCII (using the KERNAL decode tables) and
// handles key repeat itself.
//
//   kbd_scan   call once per frame
//   kbd_get    A = next PETSCII code, or 0 if none
//   kbd_clear  empty the queue and stop any repeat
// ---------------------------------------------------------------

.const CIA1_PRB     = $dc01
.const KQ_SIZE      = 16            // power of two
.const KB_DELAY     = 16            // frames before a held key repeats
.const KB_RATE      = 4             // frames between repeats

// KERNAL decode tables (key index = column*8 + row)
.const KT_NORMAL    = $eb81
.const KT_SHIFT     = $ebc2
.const KT_CBM       = $ec03
.const KT_CTRL      = $ec78

// modifier flags
.const MOD_SHIFT    = 1
.const MOD_CBM      = 2
.const MOD_CTRL     = 4

kbd_scan:
#if TEST
        jsr test_matrix         // scripted key presses (make test)
#else
        // rows held low by a joystick in port 1 would look like keys
        // in every column: find them and mask them out
        sei
        lda #$ff
        sta CIA1_PRA
!:      lda CIA1_PRB
        cmp CIA1_PRB
        bne !-
        sta kb_j1mask           // 1 = row usable

        ldx #0
ks_col: lda kb_colsel,x
        sta CIA1_PRA
!:      lda CIA1_PRB
        cmp CIA1_PRB
        bne !-
        eor #$ff                // 1 = pressed
        and kb_j1mask
        sta kb_now,x
        inx
        cpx #8
        bne ks_col
        lda #$ff
        sta CIA1_PRA
        cli
#endif
        lda #0
        sta KB_COUNT            // ignore the KERNAL's own buffer

        // anything held at all? (for kbd_wait_release)
        ldx #7
        lda #0
!:      ora kb_now,x
        dex
        bpl !-
        sta kb_any

        // modifiers
        lda #0
        sta kb_mods
        lda kb_now+1
        and #$80                // left SHIFT / SHIFT LOCK
        bne ks_shift
        lda kb_now+6
        and #$10                // right SHIFT
        beq !+
ks_shift:
        lda #MOD_SHIFT
        sta kb_mods
!:      lda kb_now+7
        and #$20                // C=
        beq !+
        lda kb_mods
        ora #MOD_CBM
        sta kb_mods
!:      lda kb_now+7
        and #$04                // CTRL
        beq !+
        lda kb_mods
        ora #MOD_CTRL
        sta kb_mods
!:
        // strip modifier keys from the matrix
        lda kb_now+1
        and #$7f
        sta kb_now+1
        lda kb_now+6
        and #$ef
        sta kb_now+6
        lda kb_now+7
        and #$db
        sta kb_now+7

        // newly pressed keys, in matrix order
        lda #0
        sta kb_newkey
        ldx #0
ks_new: lda kb_prev,x
        eor #$ff
        and kb_now,x
        beq ks_next
        sta kb_bits
        txa
        asl
        asl
        asl
        sta kb_index            // column * 8
!:      lsr kb_bits
        bcc ks_bit
        lda kb_index
        jsr kb_emit
        lda kb_index            // this key now repeats
        sta kb_rkey
        lda #KB_DELAY
        sta kb_rtimer
        inc kb_newkey
ks_bit: inc kb_index
        lda kb_bits
        bne !-
ks_next:
        lda kb_now,x
        sta kb_prev,x
        inx
        cpx #8
        bne ks_new

        // repeat
        lda kb_newkey
        bne ks_done             // a new key this frame: no repeat
        lda kb_rkey
        bmi ks_done             // $ff = none
        lsr
        lsr
        lsr
        tax                     // column
        lda kb_rkey
        and #7
        tay                     // row
        lda kb_now,x
        and kb_bitmask,y
        bne !+
        lda #$ff                // released
        sta kb_rkey
        rts
!:      dec kb_rtimer
        bne ks_done
        lda #KB_RATE
        sta kb_rtimer
        lda kb_rkey
        jsr kb_emit
ks_done:
        rts

// kb_emit - A = key index: decode with current modifiers, queue it
kb_emit:
        tay
        lda kb_mods
        and #MOD_CTRL
        beq !+
        lda KT_CTRL,y
        jmp ke_got
!:      lda kb_mods
        and #MOD_CBM
        beq !+
        lda KT_CBM,y
        jmp ke_got
!:      lda kb_mods
        and #MOD_SHIFT
        beq !+
        lda KT_SHIFT,y
        jmp ke_got
!:      lda KT_NORMAL,y
ke_got:
        cmp #$ff                // no code for this combination
        beq ke_skip
        cmp #0
        beq ke_skip
        ldy kq_head
        sta kq_buf,y
        iny
        tya
        and #KQ_SIZE-1
        cmp kq_tail
        beq ke_skip             // queue full: drop
        sta kq_head
ke_skip:
        rts

// kbd_get - A = next PETSCII code or 0 (preserves X)
kbd_get:
        ldy kq_tail
        cpy kq_head
        beq !+
        lda kq_buf,y
        pha
        iny
        tya
        and #KQ_SIZE-1
        sta kq_tail
        pla
        rts
!:      lda #0
        rts

// kbd_clear - empty queue, cancel repeat
kbd_clear:
        lda #0
        sta kq_head
        sta kq_tail
        lda #$ff
        sta kb_rkey
        rts

kb_colsel:  .byte $fe, $fd, $fb, $f7, $ef, $df, $bf, $7f
kb_bitmask: .byte $01, $02, $04, $08, $10, $20, $40, $80
kb_now:     .fill 8, 0
kb_prev:    .fill 8, 0
kb_j1mask:  .byte 0
kb_any:     .byte 0
kb_mods:    .byte 0
kb_bits:    .byte 0
kb_index:   .byte 0
kb_newkey:  .byte 0
kb_rkey:    .byte $ff
kb_rtimer:  .byte 0
kq_head:    .byte 0
kq_tail:    .byte 0
kq_buf:     .fill KQ_SIZE, 0

#if TEST
// ---------------------------------------------------------------
// Test mode: feed kb_now from a script instead of the CIA.
// Entries: .byte frames, then 8 column bytes (1 = pressed); 0 ends.
test_matrix:
        lda ts_left
        bne tm_hold
        ldy #0
        lda (ts_ptr),y          // never 0 after the end: see below
        beq tm_idle
        sta ts_left
        ldx #0
!:      iny
        lda (ts_ptr),y
        sta ts_cur,x
        inx
        cpx #8
        bne !-
        lda ts_ptr
        clc
        adc #9
        sta ts_ptr
        bcc tm_hold
        inc ts_ptr+1
tm_hold:
        dec ts_left
        ldx #7
!:      lda ts_cur,x
        sta kb_now,x
        dex
        bpl !-
        rts
tm_idle:
        ldx #7
        lda #0
!:      sta kb_now,x
        dex
        bpl !-
        rts


ts_left:    .byte 0
ts_cur:     .fill 8, 0

// column bytes:      c0   c1   c2   c3   c4   c5   c6   c7
test_script:
        .byte  5,      0,   0,   0,   0,   0,   0,   0,   0     // idle
        .byte  3,      0, $20,   0,   0,   0,   0,   0,   0     // S
        .byte  3,      0, $24,   0,   0,   0,   0,   0,   0     // S + A (rollover)
        .byte  3,      0, $04,   0,   0,   0,   0,   0,   0     // A
        .byte  3,      0,   0, $20,   0,   0,   0,   0,   0     // F
        .byte  3,      0,   0, $24,   0,   0,   0,   0,   0     // F + D (rollover)
        .byte  3,      0,   0,   0,   0,   0,   0,   0,   0
        .byte  3,      0, $84,   0,   0,   0,   0,   0,   0     // SHIFT + A
        .byte  3,      0,   0,   0,   0,   0,   0,   0,   0
        .byte  3,      0, $01,   0,   0,   0,   0,   0, $04     // CTRL + 3 (red)
        .byte  3,      0,   0, $04,   0,   0,   0,   0,   0     // D
        .byte  3,    $02,   0,   0,   0,   0,   0,   0,   0     // RETURN
        .byte 30,      0,   0, $80,   0,   0,   0,   0,   0     // hold X: repeats
        .byte  3,      0,   0,   0,   0,   0,   0,   0,   0
        .byte  3,      0,   0,   0,   0,   0,   0,   0, $80     // RUN/STOP: dialog
        .byte 10,      0,   0,   0,   0,   0,   0,   0,   0
#if TEST_EXIT
        .byte  3,      0,   0,   0, $02,   0,   0,   0,   0     // Y: exit to BASIC
#else
        .byte  3,      0,   0,   0,   0, $80,   0,   0,   0     // N: cancel
        .byte  3,      0,   0,   0,   0,   0,   0,   0,   0
        .byte  3,      0, $10,   0,   0,   0,   0,   0,   0     // Z: editing resumes
        .byte  3,      0,   0,   0,   0,   0,   0,   0,   0
        .byte  3,    $08,   0,   0,   0,   0,   0,   0,   0     // F7: about
        .byte 10,      0,   0,   0,   0,   0,   0,   0,   0
#if !TEST_ABOUT
        .byte  3,      0,   0,   0,   0,   0,   0,   0, $80     // RUN/STOP: close about
        .byte 10,      0,   0,   0,   0,   0,   0,   0,   0
        .byte  3,      0,   0,   0,   0,   0,   0,   0, $08     // 2: editing resumes
#endif
#endif
        .byte  0
#endif
