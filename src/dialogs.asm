// ---------------------------------------------------------------
// Dialogs built on the window module
// ---------------------------------------------------------------

// exit_dialog - "Are you sure?"  C=1 if Yes, C=0 if No
exit_dialog:
        jsr cursor_hide
        jsr flush_keys
        lda #<exit_win
        ldx #>exit_win
        jsr win_open
ed_wait:
        jsr wait_frame
        jsr kbd_scan
        jsr kbd_get
        and #$7f                // shifted or not
        cmp #$59                // Y
        beq ed_yes
        cmp #$4e                // N
        bne ed_wait
        jsr win_close
        jsr flush_keys
        jsr cursor_show
        clc
        rts
ed_yes:
        jsr win_close
        sec
        rts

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

about_text:
        .byte 2, 2
        .text "PETSCII EDITOR"
        .byte $ff
        .byte 3, 4
        .text "BY CBMEEKS"
        .byte $ff
        .byte 0
