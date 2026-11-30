// ---------------------------------------------------------------
// Reusable window module
//
// Descriptor (pass address in A=lo, X=hi to win_open):
//     .byte col, row        // $ff = centre on screen
//     .byte width, height   // outer size incl. border (>= 3x3)
//     .byte borderColor, panelColor
//     .word textPtr         // text list, or 0 for none
//
// Text list: records of  .byte relRow, relCol, <screen codes>, $ff
//            terminated by a single .byte 0
// Text is printed in reverse video, so it shows in the screen
// background colour on the panel colour.
//
// Windows stack: open several, close in reverse order. The
// characters and colours under each window are saved at WS_BASE
// and restored exactly by win_close.
// ---------------------------------------------------------------

.const WIN_TL = $70             // ┌
.const WIN_TR = $6e             // ┐
.const WIN_BL = $6d             // └
.const WIN_BR = $7d             // ┘
.const WIN_H  = $40             // ─
.const WIN_V  = $5d             // │
.const WIN_FILL = $a0           // reverse space

// window state (6 bytes, also pushed as the save-stack header)
win_state:
win_col:        .byte 0
win_row:        .byte 0
win_w:          .byte 0
win_h:          .byte 0
win_bcol:       .byte 0
win_pcol:       .byte 0
.const WIN_STATE_SIZE = 6

win_r:          .byte 0         // row counter
win_left:       .byte 0
win_mid:        .byte 0
win_right:      .byte 0
win_midcol:     .byte 0
win_wlast:      .byte 0
win_text:       .word 0

// ---------------------------------------------------------------
win_open:
        sta zp_txt
        stx zp_txt+1
        ldy #WIN_STATE_SIZE - 1
!:      lda (zp_txt),y
        sta win_state,y
        dey
        bpl !-
        ldy #6
        lda (zp_txt),y
        sta win_text
        iny
        lda (zp_txt),y
        sta win_text+1

        // auto-centre
        lda win_col
        cmp #$ff
        bne !+
        lda #40
        sec
        sbc win_w
        lsr
        sta win_col
!:      lda win_row
        cmp #$ff
        bne !+
        lda #25
        sec
        sbc win_h
        lsr
        sta win_row
!:
        jsr win_save
        jsr win_draw

        // text
        lda win_text
        ldx win_text+1
        sta zp_txt
        stx zp_txt+1
        ora win_text+1
        beq wo_done
wo_text:
        ldy #0
        lda (zp_txt),y
        beq wo_done
        lda zp_txt
        ldx zp_txt+1
        jsr win_print
        jmp wo_text
wo_done:
        rts

// ---------------------------------------------------------------
// win_print - A/X = text record (relRow, relCol, codes..., $ff)
// Prints into the top window. On return zp_txt points past it.
win_print:
        sta zp_txt
        stx zp_txt+1
        ldy #0
        lda (zp_txt),y
        clc
        adc win_row
        jsr win_row_ptrs
        ldy #1
        lda (zp_txt),y          // add relCol to both pointers
        clc
        adc zp_scr
        sta zp_scr
        sta zp_clr
        bcc !+
        inc zp_scr+1
        inc zp_clr+1
!:      lda zp_txt              // skip the 2-byte header
        clc
        adc #2
        sta zp_txt
        bcc !+
        inc zp_txt+1
!:      ldy #0
wp_loop:
        lda (zp_txt),y
        cmp #$ff
        beq wp_end
        ora #$80
        sta (zp_scr),y
        lda win_pcol
        sta (zp_clr),y
        iny
        bne wp_loop
wp_end:
        iny                     // past the $ff
        tya
        clc
        adc zp_txt
        sta zp_txt
        bcc !+
        inc zp_txt+1
!:      rts

// ---------------------------------------------------------------
// win_close - restore what was under the top window
win_close:
        ldx #WIN_STATE_SIZE - 1 // pop header
!:      jsr ws_pop
        sta win_state,x
        dex
        bpl !-

        lda win_h
        sta win_r
wc_row:
        dec win_r
        lda win_row
        clc
        adc win_r
        jsr win_row_ptrs
        ldy win_w
!:      dey
        jsr ws_pop
        sta (zp_clr),y
        cpy #0
        bne !-
        ldy win_w
!:      dey
        jsr ws_pop
        sta (zp_scr),y
        cpy #0
        bne !-
        lda win_r
        bne wc_row

        // reload state of the window underneath, if any
        lda zp_ws
        cmp #<WS_BASE
        bne !+
        lda zp_ws+1
        cmp #>WS_BASE
        beq wc_done
!:      lda zp_ws
        sec
        sbc #WIN_STATE_SIZE
        sta zp_txt
        lda zp_ws+1
        sbc #0
        sta zp_txt+1
        ldy #WIN_STATE_SIZE - 1
!:      lda (zp_txt),y
        sta win_state,y
        dey
        bpl !-
wc_done:
        rts

// ---------------------------------------------------------------
// internals

// win_row_ptrs - A = screen row: zp_scr/zp_clr -> (win_col, row)
win_row_ptrs:
        tax
        lda rowLo,x
        clc
        adc win_col
        sta zp_scr
        sta zp_clr
        lda rowHi,x
        adc #0
        sta zp_scr+1
        clc
        adc #>(COLRAM - SCREEN)
        sta zp_clr+1
        rts

// win_save - push screen+colour bytes, then the 6-byte header
win_save:
        lda #0
        sta win_r
ws_row:
        lda win_row
        clc
        adc win_r
        jsr win_row_ptrs
        ldy #0
!:      lda (zp_scr),y
        jsr ws_push
        iny
        cpy win_w
        bne !-
        ldy #0
!:      lda (zp_clr),y
        jsr ws_push
        iny
        cpy win_w
        bne !-
        inc win_r
        lda win_r
        cmp win_h
        bne ws_row

        ldy #0
!:      lda win_state,y
        jsr ws_push
        iny
        cpy #WIN_STATE_SIZE
        bne !-
        rts

// win_draw - border and panel
win_draw:
        ldx win_w
        dex
        stx win_wlast
        lda #0
        sta win_r
wd_row:
        lda win_r
        bne !+
        lda #WIN_TL             // top row
        ldx #WIN_H
        ldy #WIN_TR
        jmp wd_border
!:      ldx win_h
        dex
        cpx win_r
        bne !+
        lda #WIN_BL             // bottom row
        ldx #WIN_H
        ldy #WIN_BR
wd_border:
        sta win_left
        stx win_mid
        sty win_right
        lda win_bcol
        sta win_midcol
        jmp wd_draw
!:      lda #WIN_V              // middle rows
        sta win_left
        sta win_right
        lda #WIN_FILL
        sta win_mid
        lda win_pcol
        sta win_midcol
wd_draw:
        lda win_row
        clc
        adc win_r
        jsr win_row_ptrs
        ldy #0
        lda win_left
        sta (zp_scr),y
        lda win_bcol
        sta (zp_clr),y
        iny
!:      lda win_mid
        sta (zp_scr),y
        lda win_midcol
        sta (zp_clr),y
        iny
        cpy win_wlast
        bne !-
        lda win_right
        sta (zp_scr),y
        lda win_bcol
        sta (zp_clr),y
        inc win_r
        lda win_r
        cmp win_h
        bne wd_row
        rts

// ws_push - A -> save stack (preserves X, Y)
ws_push:
        sty ws_y
        ldy #0
        sta (zp_ws),y
        ldy ws_y
        inc zp_ws
        bne !+
        inc zp_ws+1
!:      rts

// ws_pop - save stack -> A (preserves X, Y)
ws_pop:
        lda zp_ws
        bne !+
        dec zp_ws+1
!:      dec zp_ws
        sty ws_y
        ldy #0
        lda (zp_ws),y
        ldy ws_y
        rts

ws_y:   .byte 0

// ---------------------------------------------------------------
// Line builder: compose a line of screen codes in line_buf, then
// write it into the top window with win_line.
//
//   lb_start    A = width: clear line_buf, column 1, reversed
//   lb_petscii  append a PETSCII character
//   lb_code     append a screen code
//   lb_text     append A/X = screen-code string ending in $ff
//   lb_dec3     append A/X (lo/hi) as 3 digits, right aligned
//   win_line    A = relative row: write line_buf at line_col,
//               ORed with line_rvs ($80 = on the panel, $00 =
//               highlighted: panel colour on the background)
// ---------------------------------------------------------------

lb_start:
        sta line_len
        lda #$20
        ldy #39
!:      sta line_buf,y
        dey
        bpl !-
        lda #0
        sta lb_pos
        lda #1
        sta line_col
        lda #$80
        sta line_rvs
        rts

lb_petscii:
        jsr p2s_raw
        // fall through
lb_code:
        ldy lb_pos
        cpy line_len
        bcs !+
        sta line_buf,y
        inc lb_pos
!:      rts

lb_text:
        sta zp_txt
        stx zp_txt+1
        ldy #0
!:      lda (zp_txt),y
        cmp #$ff
        beq !+
        sty lb_y
        jsr lb_code
        ldy lb_y
        iny
        bne !-
!:      rts

lb_dec3:
        sta lb_num
        stx lb_num+1
        lda #0
        sta lb_lead             // 0 = still in leading zeros
        // cap at 999
        lda lb_num+1
        cmp #>1000
        bcc !+
        bne lb_cap
        lda lb_num
        cmp #<1000
        bcc !+
lb_cap: lda #<999
        sta lb_num
        lda #>999
        sta lb_num+1
!:      ldx #0                  // hundreds, then tens
lb_digit:
        lda #0
        sta lb_cnt
!:      lda lb_num
        sec
        sbc lb_pow_lo,x
        tay
        lda lb_num+1
        sbc lb_pow_hi,x
        bcc !+
        sta lb_num+1
        sty lb_num
        inc lb_cnt
        bne !-
!:      lda lb_cnt
        ora lb_lead
        bne !+
        lda #$20                // leading zero -> space
        jsr lb_code
        jmp lb_nextd
!:      lda #1
        sta lb_lead
        lda lb_cnt
        ora #$30
        jsr lb_code
lb_nextd:
        inx
        cpx #2
        bne lb_digit
        lda lb_num              // ones, always shown
        ora #$30
        jmp lb_code

lb_pow_lo:  .byte <100, <10
lb_pow_hi:  .byte >100, >10

win_line:
        clc
        adc win_row
        jsr win_row_ptrs
        lda line_col
        clc
        adc zp_scr
        sta zp_scr
        sta zp_clr
        bcc !+
        inc zp_scr+1
        inc zp_clr+1
!:      ldy #0
!:      cpy line_len
        beq !+
        lda line_buf,y
        ora line_rvs
        sta (zp_scr),y
        lda win_pcol
        sta (zp_clr),y
        iny
        bne !-
!:      rts

line_buf:   .fill 40, $20
line_len:   .byte 0
line_col:   .byte 1
line_rvs:   .byte $80
lb_pos:     .byte 0
lb_y:       .byte 0
lb_num:     .word 0
lb_lead:    .byte 0
lb_cnt:     .byte 0
