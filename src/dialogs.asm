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

exit_win:
        .byte $ff, $ff          // centred
        .byte 17, 7
        .byte YELLOW, LIGHT_GREY
        .word exit_text

.encoding "screencode_upper"
exit_text:
        .byte 2, 2
        .text "ARE YOU SURE?"
        .byte $ff
        .byte 4, 2
        .text "(Y)ES OR (N)O"
        .byte $ff
        .byte 0
