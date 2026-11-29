// ---------------------------------------------------------------
// Cursor sprite: 8x8 hi-res block in sprite 0, flashing
// ---------------------------------------------------------------

cursor_init:
        ldx #62
!:      lda cursor_sprite,x
        sta SPR_DATA,x
        dex
        bpl !-
        lda #SPR_BLOCK
        sta SPR_PTRS
        lda #WHITE
        sta VIC_SP0COL
        lda VIC_SPMC            // hi-res
        and #$fe
        sta VIC_SPMC
        lda VIC_SPXEXP          // no expansion
        and #$fe
        sta VIC_SPXEXP
        lda VIC_SPYEXP
        and #$fe
        sta VIC_SPYEXP
        lda VIC_SPPRIO          // in front of characters
        and #$fe
        sta VIC_SPPRIO
        lda #0
        sta cursor_hidden
        jsr cursor_moved
        rts

// cursor_update - call once per frame: position + flash
cursor_update:
        lda cursor_hidden
        bne cu_off

        // X = 24 + col*8 (9 bits)
        lda #0
        sta cu_msb
        lda cur_col
        asl
        asl
        asl
        rol cu_msb              // carry out when col >= 32
        clc
        adc #24
        sta VIC_SP0X
        lda cu_msb
        adc #0
        sta cu_msb
        lda VIC_SPXMSB
        and #$fe
        ora cu_msb
        sta VIC_SPXMSB

        // Y = 50 + row*8
        lda cur_row
        asl
        asl
        asl
        clc
        adc #50
        sta VIC_SP0Y

        // flash: on for 16 frames, off for 16
        inc flash_ctr
        lda flash_ctr
        and #$10
        bne cu_off
        lda VIC_SPENA
        ora #$01
        sta VIC_SPENA
        rts
cu_off:
        lda VIC_SPENA
        and #$fe
        sta VIC_SPENA
        rts

// cursor_moved - restart flash phase so cursor shows immediately
cursor_moved:
        lda #$ff                // next update increments to 0 -> visible
        sta flash_ctr
        rts

cursor_hide:
        lda #1
        sta cursor_hidden
        lda VIC_SPENA
        and #$fe
        sta VIC_SPENA
        rts

cursor_show:
        lda #0
        sta cursor_hidden
        jmp cursor_moved

cursor_hidden:  .byte 0
flash_ctr:      .byte 0
cu_msb:         .byte 0

cursor_sprite:
        .fill 8, [$ff, $00, $00]
        .fill 13*3, 0
