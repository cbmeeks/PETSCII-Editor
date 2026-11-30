// ---------------------------------------------------------------
// input_field - edit file_name / file_len inside the top window.
//   in_row, in_col: position relative to the window
// The field is FNAME_MAX cells wide, drawn as light text on the
// background colour, with a blinking block cursor.
// Returns C=0 on RETURN (name not empty), C=1 on RUN/STOP.
// ---------------------------------------------------------------

input_field:
        lda #0
        sta in_blink
if_loop:
        jsr if_draw
        jsr wait_frame
        jsr kbd_scan
        inc in_blink
        jsr kbd_get
        cmp #0
        beq if_loop
        ldx #0                  // show the cursor after any key
        stx in_blink

        cmp #K_RETURN
        bne !+
        lda file_len
        beq if_loop
        jsr if_draw_plain
        clc
        rts
!:      cmp #K_STOP
        bne !+
        sec
        rts
!:      cmp #K_DEL
        bne !+
        lda file_len
        beq if_loop
        dec file_len
        jmp if_loop

        // allowed: $20-$5f except " * , : ? =
!:      cmp #$20
        bcc if_loop
        cmp #$60
        bcs if_loop
        ldx #if_bad_end - if_bad - 1
!:      cmp if_bad,x
        beq if_loop
        dex
        bpl !-
        ldx file_len
        cpx #FNAME_MAX
        bcs if_loop
        sta file_name,x
        inc file_len
        jmp if_loop

// if_draw - the field with the cursor (blinking every 16 frames)
if_draw:
        jsr if_build
        lda file_len
        cmp #FNAME_MAX
        bcs !+
        lda in_blink
        and #$10
        bne !+
        ldy file_len
        lda #$a0                // block cursor
        sta line_buf,y
!:      lda in_row
        jmp win_line

// if_draw_plain - the field without the cursor
if_draw_plain:
        jsr if_build
        lda in_row
        jmp win_line

if_build:
        lda #FNAME_MAX
        jsr lb_start
        lda in_col
        sta line_col
        lda #0
        sta line_rvs
        ldx #0
!:      cpx file_len
        beq !+
        lda file_name,x
        stx in_x
        jsr lb_petscii
        ldx in_x
        inx
        bne !-
!:      rts

if_bad:     .byte $22, $2a, $2c, $3a, $3f, $3d
if_bad_end:

in_row:     .byte 0
in_col:     .byte 0
in_blink:   .byte 0
in_x:       .byte 0
