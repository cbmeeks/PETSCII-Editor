// ---------------------------------------------------------------
// PETSCII Editor - constants
// ---------------------------------------------------------------

// Memory
.const SCREEN     = $0400
.const COLRAM     = $d800
.const SPR_PTRS   = SCREEN + $3f8
.const SPR_DATA   = $0340          // block 13 (tape buffer)
.const SPR_BLOCK  = SPR_DATA / 64
.const WS_BASE    = $c000          // window save stack ($c000-$cfff)
.const PIC_BUF    = $4000          // picture snapshot / load target
.const PIC_SIZE   = 2002           // 1000 chars + 1000 colours + border + bg
.const DIR_BUF    = $5000          // directory entries
.const DIR_MAX    = 144
.const DIR_ENTRY  = 32
.const FNAME_MAX  = 16
.const DEVICE     = 8

// Zero page (free while KERNAL runs without RS232)
.const zp_scr     = $fb            // screen pointer
.const zp_clr     = $fd            // colour RAM pointer
.const zp_ws      = $f7            // window save-stack pointer (persistent)
.const zp_txt     = $f9            // text / descriptor pointer
.const ts_ptr     = $02            // test build only: script pointer
.const zp_dir     = $22            // directory entry pointer (BASIC temp)
.const zp_tmp     = $24            // SAVE start pointer (BASIC temp)

// VIC-II
.const VIC_SP0X   = $d000
.const VIC_SP0Y   = $d001
.const VIC_SPXMSB = $d010
.const VIC_CTRL1  = $d011
.const VIC_RASTER = $d012
.const VIC_SPENA  = $d015
.const VIC_SPYEXP = $d017
.const VIC_IRQFLAG = $d019
.const VIC_MEMPTR = $d018
.const VIC_SPPRIO = $d01b
.const VIC_SPMC   = $d01c
.const VIC_SPXEXP = $d01d
.const VIC_BORDER = $d020
.const VIC_BG     = $d021
.const VIC_SP0COL = $d027

// CIA
.const CIA1_PRA   = $dc00          // joystick port 2

// KERNAL / system
.const CLRSCR     = $e544
.const SETMSG     = $ff90
.const READST     = $ffb7
.const SETLFS     = $ffba
.const SETNAM     = $ffbd
.const OPEN       = $ffc0
.const CLOSE      = $ffc3
.const CHKIN      = $ffc6
.const CHKOUT     = $ffc9
.const CLRCHN     = $ffcc
.const CHRIN      = $ffcf
.const CHROUT     = $ffd2
.const LOAD       = $ffd5
.const SAVE       = $ffd8
.const KB_COUNT   = $c6            // chars in keyboard buffer
.const KB_CURKEY  = $cb            // current key matrix code ($40 = none)
.const TXT_COLOR  = $0286
.const SHIFT_LOCK = $0291          // $80 = disable SHIFT+C= charset switch

// PETSCII control codes
.const K_STOP     = $03
.const K_F1       = $85
.const K_F3       = $86
.const K_F7       = $88
.const K_RETURN   = $0d
.const K_DOWN     = $11
.const K_RVSON    = $12
.const K_HOME     = $13
.const K_DEL      = $14
.const K_RIGHT    = $1d
.const K_UP       = $91
.const K_RVSOFF   = $92
.const K_LEFT     = $9d

// Colours
.const BLACK      = 0
.const WHITE      = 1
.const RED        = 2
.const YELLOW     = 7
.const LIGHT_BLUE = 14
.const LIGHT_GREY = 15
