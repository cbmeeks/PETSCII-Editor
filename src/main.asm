// ---------------------------------------------------------------
// PETSCII Editor
// Paint PETSCII characters with keyboard / joystick (port 2),
// save and load pictures on disk.
// Build: make      Run: make run
// ---------------------------------------------------------------
#import "const.asm"

BasicUpstart2(start)

start:
        jsr init
main_loop:
        jsr wait_frame
        jsr kbd_scan
        jsr cursor_update
        jsr joy_poll
        jsr key_poll            // C=1 -> user confirmed exit
        bcc main_loop
        jmp do_exit

// ---------------------------------------------------------------
init:
        // remember system settings we change
        lda SHIFT_LOCK
        sta save_shift
        lda VIC_MEMPTR
        sta save_memptr

        lda #$80
        sta SHIFT_LOCK          // no SHIFT+C= charset toggle
        lda #$15
        sta VIC_MEMPTR          // upper case / graphics charset

        lda #BLACK
        sta VIC_BORDER
        sta VIC_BG

        // clear screen and colour RAM
        ldx #0
!:      lda #$20
        sta SCREEN,x
        sta SCREEN+$100,x
        sta SCREEN+$200,x
        sta SCREEN+$2e8,x
        lda #LIGHT_BLUE
        sta COLRAM,x
        sta COLRAM+$100,x
        sta COLRAM+$200,x
        sta COLRAM+$2e8,x
        inx
        bne !-

        lda #LIGHT_BLUE
        sta paint_color
        lda #0
        sta cur_col
        sta cur_row
        sta rvs_flag
        lda #$20
        sta last_code

        lda #<WS_BASE
        sta zp_ws
        lda #>WS_BASE
        sta zp_ws+1

#if TEST
        lda #<test_script
        sta ts_ptr
        lda #>test_script
        sta ts_ptr+1
#endif
        jsr disk_init
        jsr frame_init
        jsr kbd_clear
        jsr flush_keys
        jsr cursor_init
        rts

// ---------------------------------------------------------------
// wait_frame - sync to raster line $fb once per frame.
// Polls the VIC raster latch ($d019 bit 0; the raster IRQ itself
// stays disabled), so a frame is never missed even when the KERNAL
// IRQ runs across line $fb.
frame_init:
        lda #$fb
        sta VIC_RASTER
        lda VIC_CTRL1
        and #$7f
        sta VIC_CTRL1
        lda #$01
        sta VIC_IRQFLAG
        rts

wait_frame:
        lda #$01
!:      bit VIC_IRQFLAG
        beq !-
        sta VIC_IRQFLAG         // acknowledge
        rts

// ---------------------------------------------------------------
// flush_keys - wait until no key is held, then empty all buffers
flush_keys:
!:      jsr wait_frame
        jsr kbd_scan
        lda kb_any
        bne !-
        jsr kbd_clear
        lda #0
        sta KB_COUNT
        rts

// ---------------------------------------------------------------
do_exit:
        lda #0
        sta VIC_SPENA
        lda save_shift
        sta SHIFT_LOCK
        lda save_memptr
        sta VIC_MEMPTR
        lda #14
        sta VIC_BORDER
        sta TXT_COLOR
        lda #6
        sta VIC_BG
        jsr flush_keys
        jsr CLRSCR
        rts                     // back to BASIC (READY.)

save_shift:     .byte 0
save_memptr:    .byte 0

#import "cursor.asm"
#import "canvas.asm"
#import "keyboard.asm"
#import "input.asm"
#import "window.asm"
#import "dialogs.asm"
#import "textinput.asm"
#import "picture.asm"
#import "disk.asm"
#import "savedlg.asm"
#import "explorer.asm"
