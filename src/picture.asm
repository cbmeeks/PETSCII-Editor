// ---------------------------------------------------------------
// Picture buffer: copy the canvas to / from PIC_BUF
//   +0    1000 screen codes
//   +1000 1000 colours (low nybble)
//   +2000 border colour
//   +2001 background colour
// ---------------------------------------------------------------

// pic_snapshot - canvas -> PIC_BUF (call before any window opens)
pic_snapshot:
        ldx #0
!:      .for (var p = 0; p < 4; p++) {
            lda SCREEN + p*250,x
            sta PIC_BUF + p*250,x
            lda COLRAM + p*250,x
            and #$0f
            sta PIC_BUF + 1000 + p*250,x
        }
        inx
        cpx #250
        bne !-
        lda VIC_BORDER
        and #$0f
        sta PIC_BUF + 2000
        lda VIC_BG
        and #$0f
        sta PIC_BUF + 2001
        rts

// pic_restore - PIC_BUF -> canvas (call after all windows closed)
pic_restore:
        ldx #0
!:      .for (var p = 0; p < 4; p++) {
            lda PIC_BUF + p*250,x
            sta SCREEN + p*250,x
            lda PIC_BUF + 1000 + p*250,x
            sta COLRAM + p*250,x
        }
        inx
        cpx #250
        bne !-
        lda PIC_BUF + 2000
        sta VIC_BORDER
        lda PIC_BUF + 2001
        sta VIC_BG
        rts
