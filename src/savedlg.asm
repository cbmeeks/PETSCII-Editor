// ---------------------------------------------------------------
// F3 - Save as
// ---------------------------------------------------------------

.const SD_FIELD_ROW = 3
.const SD_STATUS_ROW = 5

save_dialog:
        jsr cursor_hide
        jsr pic_snapshot        // before any window covers the canvas
        jsr flush_keys
        lda #<save_win
        ldx #>save_win
        jsr win_open
sd_input:
        lda #<sd_help
        ldx #>sd_help
        jsr sd_status
        lda #SD_FIELD_ROW
        sta in_row
        lda #3
        sta in_col
        jsr input_field
        bcs sd_close            // RUN/STOP

        lda #<sd_reading
        ldx #>sd_reading
        jsr sd_status
        jsr disk_read_dir
        bcs sd_error
        jsr name_exists
        bcc sd_save
        lda #<replace_win
        ldx #>replace_win
        jsr ask_yes_no
        bcc sd_input            // N: back to the name
        jsr disk_scratch
        bcs sd_error
sd_save:
        lda #<sd_saving
        ldx #>sd_saving
        jsr sd_status
        jsr disk_save
        bcs sd_error
sd_close:
        jsr win_close
        jsr flush_keys
        jsr cursor_show
        clc
        rts
sd_error:
        jsr show_error
        jmp sd_input

// sd_status - A/X = screen-code text for the status row
sd_status:
        pha
        txa
        pha
        lda #22
        jsr lb_start
        pla
        tax
        pla
        jsr lb_text
        lda #SD_STATUS_ROW
        jmp win_line

save_win:
        .byte $ff, $ff
        .byte 24, 7
        .byte YELLOW, LIGHT_GREY
        .word save_text

replace_win:
        .byte $ff, $ff
        .byte 26, 7
        .byte RED, LIGHT_GREY
        .word replace_text

.encoding "screencode_upper"
save_text:
        .byte 1, 2
        .text "SAVE AS:"
        .byte $ff
        .byte 0
replace_text:
        .byte 2, 2
        .text "FILE EXISTS."
        .byte $ff
        .byte 4, 2
        .text "REPLACE? (Y)ES OR (N)O"
        .byte $ff
        .byte 0
sd_help:    .text " RETURN=SAVE STOP=QUIT"
            .byte $ff
sd_reading: .text " READING DISK..."
            .byte $ff
sd_saving:  .text " SAVING..."
            .byte $ff
