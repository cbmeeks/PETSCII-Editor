// ---------------------------------------------------------------
// Input: key handling (codes from keyboard.asm) and joystick port 2
// ---------------------------------------------------------------

// key_poll - handle every queued key; returns C=1 if exit confirmed
key_poll:
        jsr kbd_get
        cmp #0
        beq kp_none
        jsr handle_key
        bcc key_poll
        rts

// handle_key - A = PETSCII code; returns C=1 if exit confirmed
handle_key:
        cmp #K_STOP
        bne !+
        jmp exit_dialog         // returns C=1 for Yes, C=0 for No
!:      cmp #K_F7
        bne !+
        jmp about_dialog        // returns C=0

        // control keys
!:      ldx #ctl_keys_end - ctl_keys - 1
!:      cmp ctl_keys,x
        beq kp_ctl
        dex
        bpl !-

        // colour keys: table index = colour number
        ldx #15
!:      cmp color_keys,x
        beq kp_color
        dex
        bpl !-

        // printable? ($20-$7f, $a0-$ff)
        tay
        and #$7f
        cmp #$20
        bcc kp_none
        tya
        jsr canvas_type
kp_none:
        clc
        rts

kp_color:
        stx paint_color
        clc
        rts

kp_ctl:
        jsr kp_dispatch
        clc
        rts
kp_dispatch:
        lda ctl_hi,x
        pha
        lda ctl_lo,x
        pha
        rts

ctl_keys:
        .byte K_RIGHT, K_LEFT, K_DOWN, K_UP, K_HOME, K_RETURN, K_DEL, K_RVSON, K_RVSOFF
ctl_keys_end:
.var ctl_handlers = List().add(move_right, move_left, move_down, move_up, move_home, key_return, key_del, rvs_on, rvs_off)
ctl_lo: .fill ctl_handlers.size(), <(ctl_handlers.get(i) - 1)
ctl_hi: .fill ctl_handlers.size(), >(ctl_handlers.get(i) - 1)

// PETSCII colour codes, in C64 colour order 0-15
color_keys:
        .byte $90, $05, $1c, $9f, $9c, $1e, $1f, $9e
        .byte $81, $95, $96, $97, $98, $99, $9a, $9b

// ---------------------------------------------------------------
// joy_poll - port 2, with auto-repeat; fire stamps last char
.const JOY_DELAY1 = 12
.const JOY_DELAY2 = 4

joy_poll:
        lda CIA1_PRA
        eor #$ff
        and #$1f
        sta joy_now

        // fire, on press edge only
        and #$10
        beq !+
        lda joy_prev
        and #$10
        bne !+
        jsr canvas_stamp
!:
        lda joy_now
        and #$0f
        bne jp_dir
        lda #0                  // centred: reset repeat
        sta joy_delay
        jmp jp_done
jp_dir:
        lda joy_delay
        beq jp_first
        dec joy_delay
        bne jp_done
        lda #JOY_DELAY2
        sta joy_delay
        jmp jp_move
jp_first:
        lda #JOY_DELAY1
        sta joy_delay
jp_move:
        lda joy_now
        sta joy_bits
        lsr joy_bits
        bcc !+
        jsr move_up
!:      lsr joy_bits
        bcc !+
        jsr move_down
!:      lsr joy_bits
        bcc !+
        jsr move_left
!:      lsr joy_bits
        bcc jp_done
        jsr move_right
jp_done:
        lda joy_now
        sta joy_prev
        rts

joy_now:        .byte 0
joy_prev:       .byte 0
joy_delay:      .byte 0
joy_bits:       .byte 0
