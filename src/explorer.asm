// ---------------------------------------------------------------
// F1 - File explorer: list the disk directory, load a picture
// ---------------------------------------------------------------

.const EX_HDR_ROW  = 1
.const EX_LIST_ROW = 3
.const EX_ROWS     = 17
.const EX_FREE_ROW = 20
.const EX_INNER    = 32
.const PIC_BLOCKS  = 8          // a picture file is always 8 blocks

explorer:
        jsr cursor_hide
        jsr flush_keys
        lda #<exp_win
        ldx #>exp_win
        jsr win_open
        lda #<ex_reading
        ldx #>ex_reading
        jsr ex_message
        jsr disk_read_dir
        bcc !+
        jsr show_error
        jmp ex_close
!:      lda #0
        sta ex_sel
        sta ex_top
ex_redraw:
        jsr ex_draw
ex_loop:
        jsr wait_frame
        jsr kbd_scan
        jsr joy_read
        sta ex_joy
        and #$01
        bne ex_up
        lda ex_joy
        and #$02
        bne ex_down
        lda ex_joy
        and #$10
        bne ex_load
        jsr kbd_get
        cmp #K_UP
        beq ex_up
        cmp #K_DOWN
        beq ex_down
        cmp #K_RETURN
        beq ex_load
        cmp #K_STOP
        bne ex_loop
ex_close:
        jsr win_close
        jsr flush_keys
        jsr cursor_show
        clc
        rts

ex_down:
        lda ex_sel
        clc
        adc #1
        cmp dir_count
        bcs ex_loop
        sta ex_sel
        sec
        sbc ex_top
        cmp #EX_ROWS
        bcc ex_redraw
        inc ex_top
        jmp ex_redraw

ex_up:
        lda ex_sel
        beq ex_loop
        dec ex_sel
        lda ex_sel
        cmp ex_top
        bcs ex_redraw
        sta ex_top
        jmp ex_redraw

ex_load:
        lda dir_count
        beq ex_loop
        lda ex_sel
        jsr entry_ptr
        ldy #DE_BLOCKS          // only an 8-block SEQ can be a picture
        lda (zp_dir),y
        cmp #PIC_BLOCKS
        bne ex_notpic
        iny
        lda (zp_dir),y
        bne ex_notpic
        jsr entry_is_seq
        bcc ex_notpic
        jsr entry_take_name
        lda #<ex_loading
        ldx #>ex_loading
        jsr ex_message
        jsr disk_load
        bcs ex_error
        jsr win_close           // the old canvas comes back...
        jsr pic_restore         // ...and the picture replaces it
        lda #0
        sta cur_col
        sta cur_row
        jsr flush_keys
        jsr cursor_show
        clc
        rts
ex_notpic:
        lda #<msg_not_picture
        ldx #>msg_not_picture
        jsr set_status
ex_error:
        jsr show_error
        jmp ex_redraw

// ex_message - A/X = screen-code text, shown on the free-blocks row
ex_message:
        pha
        txa
        pha
        lda #EX_INNER
        jsr lb_start
        pla
        tax
        pla
        jsr lb_text
        lda #EX_FREE_ROW
        jmp win_line

// ex_draw - header, visible entries with the selection, free blocks
ex_draw:
        lda #EX_INNER           // header, highlighted
        jsr lb_start
        ldx #0
!:      cpx dir_hdr_len
        beq !+
        lda dir_hdr,x
        stx ex_x
        jsr lb_petscii
        ldx ex_x
        inx
        bne !-
!:      lda #0
        sta line_rvs
        lda #EX_HDR_ROW
        jsr win_line

        lda #0
        sta ex_r
ed_row:
        lda #EX_INNER
        jsr lb_start
        lda ex_top
        clc
        adc ex_r
        sta ex_i
        cmp dir_count
        bcs ed_none
        jsr entry_ptr
        ldy #DE_BLOCKS+1
        lda (zp_dir),y
        tax
        dey
        lda (zp_dir),y
        jsr lb_dec3
        lda #$20
        jsr lb_code
        ldy #DE_TEXTLEN
        lda (zp_dir),y
        clc
        adc #DE_TEXT
        sta ex_end
        ldy #DE_TEXT
!:      cpy ex_end
        beq !+
        lda (zp_dir),y
        sty ex_y
        jsr lb_petscii
        ldy ex_y
        iny
        bne !-
!:      lda ex_i
        cmp ex_sel
        bne ed_put
        lda #0                  // the selected entry
        sta line_rvs
        jmp ed_put
ed_none:
        lda dir_count           // empty disk
        ora ex_r
        bne ed_put
        lda #<ex_nofiles
        ldx #>ex_nofiles
        jsr lb_text
ed_put:
        lda ex_r
        clc
        adc #EX_LIST_ROW
        jsr win_line
        inc ex_r
        lda ex_r
        cmp #EX_ROWS
        bne ed_row

        lda #EX_INNER           // blocks free
        jsr lb_start
        lda dir_free
        ldx dir_free+1
        jsr lb_dec3
        lda #$20
        jsr lb_code
        ldx #0
!:      cpx dir_free_len
        beq !+
        lda dir_free_text,x
        stx ex_x
        jsr lb_petscii
        ldx ex_x
        inx
        bne !-
!:      lda #EX_FREE_ROW
        jmp win_line

ex_sel:     .byte 0
ex_top:     .byte 0
ex_joy:     .byte 0
ex_r:       .byte 0
ex_i:       .byte 0
ex_x:       .byte 0
ex_y:       .byte 0
ex_end:     .byte 0

exp_win:
        .byte 3, 1
        .byte 34, 23
        .byte YELLOW, LIGHT_GREY
        .word exp_text

.encoding "screencode_upper"
exp_text:
        .byte 21, 3
        .text "RETURN=LOAD  RUN/STOP=CLOSE"
        .byte $ff
        .byte 0
ex_reading: .text "READING DISK..."
            .byte $ff
ex_loading: .text "LOADING..."
            .byte $ff
ex_nofiles: .text "NO FILES"
            .byte $ff
