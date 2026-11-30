// ---------------------------------------------------------------
// Canvas: cursor position, putting characters, cursor movement
// ---------------------------------------------------------------

// set_row_ptrs - zp_scr / zp_clr -> start of row X
set_row_ptrs:
        lda rowLo,x
        sta zp_scr
        sta zp_clr
        lda rowHi,x
        sta zp_scr+1
        clc
        adc #>(COLRAM - SCREEN)
        sta zp_clr+1
        rts

// canvas_type - A = PETSCII printable code: paint it and advance
canvas_type:
        jsr petscii_to_screen
        sta last_code
        jsr put_code
        jmp advance

// canvas_stamp - paint the last typed char at cursor (no move)
canvas_stamp:
        lda last_code
        // fall through

// put_code - A = screen code, written with paint colour at cursor
put_code:
        pha
        ldx cur_row
        jsr set_row_ptrs
        ldy cur_col
        pla
        sta (zp_scr),y
        lda paint_color
        sta (zp_clr),y
        rts

// petscii_to_screen - A = PETSCII -> A = screen code (+rvs flag)
petscii_to_screen:
        jsr p2s_raw
        ldx rvs_flag
        beq !+
        ora #$80
!:      rts

// p2s_raw - A = PETSCII -> A = screen code (no reverse)
p2s_raw:
        cmp #$ff
        bne !+
        lda #$5e
        rts
!:      cmp #$c0                // $c0-$fe -> $40-$7e
        bcc !+
        sbc #$80
        rts
!:      cmp #$a0                // $a0-$bf -> $60-$7f
        bcc !+
        sbc #$40
        rts
!:      cmp #$60                // $60-$7f -> $40-$5f
        bcc !+
        sbc #$20
        rts
!:      cmp #$40                // $40-$5f -> $00-$1f
        bcc !+                  // $20-$3f unchanged
        sbc #$40
!:      rts

// --- cursor movement (clamped at the edges) --------------------
move_right:
        lda cur_col
        cmp #39
        bcs !+
        inc cur_col
!:      jmp cursor_moved

move_left:
        lda cur_col
        beq !+
        dec cur_col
!:      jmp cursor_moved

move_down:
        lda cur_row
        cmp #24
        bcs !+
        inc cur_row
!:      jmp cursor_moved

move_up:
        lda cur_row
        beq !+
        dec cur_row
!:      jmp cursor_moved

move_home:
        lda #0
        sta cur_col
        sta cur_row
        jmp cursor_moved

// advance - after typing: right, wrapping to next line; stop at end
advance:
        lda cur_col
        cmp #39
        bcc move_right
        lda cur_row
        cmp #24
        bcs !+
        lda #0
        sta cur_col
        inc cur_row
!:      jmp cursor_moved

// RETURN - column 0 of next row
key_return:
        lda #0
        sta cur_col
        jmp move_down

// DEL - move left, erase
key_del:
        jsr move_left
        lda #$20
        jmp put_code

rvs_on:
        lda #1
        sta rvs_flag
        rts

rvs_off:
        lda #0
        sta rvs_flag
        rts

cur_col:        .byte 0
cur_row:        .byte 0
paint_color:    .byte 0
rvs_flag:       .byte 0
last_code:      .byte $20

rowLo:  .fill 25, <(SCREEN + i*40)
rowHi:  .fill 25, >(SCREEN + i*40)
