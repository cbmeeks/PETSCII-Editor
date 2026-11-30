// ---------------------------------------------------------------
// Dialogs built on the window module
// ---------------------------------------------------------------

// exit_dialog - "Are you sure?"  C=1 if Yes, C=0 if No
exit_dialog:
        jsr cursor_hide
        lda #<exit_win
        ldx #>exit_win
        jsr ask_yes_no
        bcs !+
        jsr cursor_show
        clc
!:      rts

// ask_yes_no - A/X = window descriptor. Opens it, waits for Y or N
// (shifted or not), closes it. Returns C=1 for Yes, C=0 for No.
ask_yes_no:
        pha
        txa
        pha
        jsr flush_keys
        pla
        tax
        pla
        jsr win_open
ay_wait:
        jsr wait_frame
        jsr kbd_scan
        jsr kbd_get
        and #$7f                // shifted or not
        cmp #$59                // Y
        beq ay_yes
        cmp #$4e                // N
        bne ay_wait
        jsr win_close
        jsr flush_keys
        clc
        rts
ay_yes:
        jsr win_close
        jsr flush_keys
        sec
        rts

// show_error - window with status_text (the drive's message) and
// "PRESS RETURN"; closes on RETURN or RUN/STOP
show_error:
        lda status_len          // at most 34 characters
        cmp #35
        bcc !+
        lda #34
        sta status_len
!:      clc                     // width = message + 4, at least 26
        adc #4                  // (covers the Save As window)
        cmp #26
        bcs !+
        lda #26
!:      sta err_win+2
        jsr flush_keys
        lda #<err_win
        ldx #>err_win
        jsr win_open
        lda err_win+2
        sec
        sbc #2
        sta se_inner
        jsr lb_start
        ldx #0
!:      cpx status_len
        beq !+
        lda status_text,x
        stx se_x
        jsr lb_petscii
        ldx se_x
        inx
        bne !-
!:      lda se_inner            // centre the message

        sec
        sbc status_len
        lsr
        clc
        adc #1
        sta line_col
        lda status_len
        sta line_len
        lda #2
        jsr win_line
        lda se_inner
        jsr lb_start
        lda se_inner
        sec
        sbc #12
        lsr
        clc
        adc #1
        sta line_col
        lda #12
        sta line_len
        lda #<press_return
        ldx #>press_return
        jsr lb_text
        lda #4
        jsr win_line
!:      jsr wait_frame
        jsr kbd_scan
        jsr kbd_get
        cmp #K_RETURN
        beq !+
        cmp #K_STOP
        bne !-
!:      jsr win_close
        jmp flush_keys

se_inner:   .byte 0
se_x:       .byte 0

err_win:
        .byte $ff, $ff
        .byte 26, 7             // width set by show_error
        .byte RED, LIGHT_GREY
        .word 0

// about_dialog - "PETSCII EDITOR / BY CBMEEKS", closed with RUN/STOP
about_dialog:
        jsr cursor_hide
        jsr flush_keys
        lda #<about_win
        ldx #>about_win
        jsr win_open
!:      jsr wait_frame
        jsr kbd_scan
        jsr kbd_get
        cmp #K_STOP
        bne !-
        jsr win_close
        jsr flush_keys          // don't let RUN/STOP reach the editor
        jsr cursor_show
        clc
        rts

exit_win:
        .byte $ff, $ff          // centred
        .byte 17, 7
        .byte YELLOW, LIGHT_GREY
        .word exit_text

about_win:
        .byte $ff, $ff          // centred
        .byte 18, 6
        .byte YELLOW, LIGHT_GREY
        .word about_text

.encoding "screencode_upper"
exit_text:
        .byte 2, 2
        .text "ARE YOU SURE?"
        .byte $ff
        .byte 4, 2
        .text "(Y)ES OR (N)O"
        .byte $ff
        .byte 0

press_return:
        .text "PRESS RETURN"
        .byte $ff

about_text:
        .byte 2, 2
        .text "PETSCII EDITOR"
        .byte $ff
        .byte 3, 4
        .text "BY CBMEEKS"
        .byte $ff
        .byte 0
