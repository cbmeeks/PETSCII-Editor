// ---------------------------------------------------------------
// Disk access through the KERNAL ROM (device DEVICE)
//
//   disk_init       KERNAL messages off
//   disk_read_dir   read the directory into DIR_BUF       C=1 on error
//   disk_status     read the drive's error channel        C=1 on error
//   disk_scratch    delete file_name                      C=1 on error
//   disk_save       write PIC_BUF to SEQ file file_name   C=1 on error
//   disk_load       read SEQ file file_name into PIC_BUF  C=1 on error
//   name_exists     C=1 if file_name is in the directory
//
// On error, status_text / status_len hold the message (PETSCII),
// e.g. "72,DISK FULL,00,00" or "DEVICE NOT PRESENT".
//
// Directory entry (DIR_ENTRY bytes at DIR_BUF + n*32):
//   +0,+1  blocks
//   +2     name length
//   +3     text length (<= 28)
//   +4..   text from the opening quote: "NAME"   PRG
// ---------------------------------------------------------------

.const DE_BLOCKS  = 0
.const DE_NAMELEN = 2
.const DE_TEXTLEN = 3
.const DE_TEXT    = 4
.const DE_TEXTMAX = 28
.const LN_MAX     = 40

disk_init:
        lda #0
        jmp SETMSG

// ---------------------------------------------------------------
// disk_status - read the error channel into status_text.
// Returns A = error number, C=1 if it is 20 or more.
disk_status:
        lda #0
        sta status_len
        lda #15
        ldx #DEVICE
        ldy #15
        jsr SETLFS
        lda #0
        jsr SETNAM
        jsr OPEN
        bcs ds_fail
        ldx #15
        jsr CHKIN
        bcs ds_fail
ds_read:
        jsr CHRIN
        cmp #$0d
        beq ds_end
        ldy status_len
        cpy #LN_MAX
        bcs !+
        sta status_text,y
        inc status_len
!:      jsr READST
        beq ds_read
        and #$80                // device not present
        bne ds_fail
ds_end:
        jsr CLRCHN
        lda #15
        jsr CLOSE
        // error number from the first two digits
        lda status_len
        cmp #2
        bcc ds_bad
        lda status_text
        sec
        sbc #$30                // '0'
        cmp #10
        bcs ds_bad
        asl                     // *10 = *8 + *2
        sta ds_tmp
        asl
        asl
        adc ds_tmp
        sta ds_tmp
        lda status_text+1
        sec
        sbc #$30                // '0'
        cmp #10
        bcs ds_bad
        adc ds_tmp
        sta disk_err
        cmp #20                 // C=1 for errors
        rts
ds_bad:
        lda #$ff
        sta disk_err
        sec
        rts
ds_fail:
        jsr CLRCHN
        lda #15
        jsr CLOSE
        // fall through

// disk_not_present - set the message and return C=1
disk_not_present:
        lda #<msg_not_present
        ldx #>msg_not_present
        // fall through

// set_status - A/X = PETSCII message ending in 0; returns C=1
set_status:
        sta zp_tmp
        stx zp_tmp+1
        ldy #0
!:      lda (zp_tmp),y
        beq !+
        sta status_text,y
        iny
        cpy #LN_MAX
        bne !-
!:      sty status_len
        lda #$ff
        sta disk_err
        sec
        rts

// ---------------------------------------------------------------
// disk_read_dir - OPEN 2,8,0,"$" and parse the BASIC-style listing
disk_read_dir:
        lda #0
        sta dir_count
        sta dir_hdr_len
        sta dir_free_len
        sta dir_free
        sta dir_free+1
        sta dir_line_no
        lda #2
        ldx #DEVICE
        ldy #0
        jsr SETLFS
        lda #1
        ldx #<dir_name
        ldy #>dir_name
        jsr SETNAM
        jsr OPEN
        bcs drd_fail
        ldx #2
        jsr CHKIN
        bcs drd_fail
        jsr READST
        and #$80
        bne drd_fail

        jsr rd_byte             // load address
        jsr rd_byte
        lda rd_st
        bne drd_end
drd_line:
        jsr rd_byte             // link: 0/0 = end of listing
        sta ds_tmp
        jsr rd_byte
        ora ds_tmp
        beq drd_end
        lda rd_st
        bne drd_end
        jsr rd_byte
        sta ln_blocks
        jsr rd_byte
        sta ln_blocks+1
        lda #0
        sta ln_len
drd_chr:
        jsr rd_byte
        beq drd_eol             // 0 ends the line
        ldy rd_st
        bne drd_eol
        cmp #$20                // drop control codes ($00-$1f, $80-$9f)
        bcc drd_chr
        tay
        and #$7f
        cmp #$20
        bcc drd_chr
        tya
        ldy ln_len
        bne !+
        cmp #$20                // and leading spaces
        beq drd_chr
!:      cpy #LN_MAX
        bcs drd_chr
        sta ln_text,y
        inc ln_len
        jmp drd_chr
drd_eol:
        jsr drd_store
        inc dir_line_no
        lda rd_st
        beq drd_line
drd_end:
        jsr CLRCHN
        lda #2
        jsr CLOSE
        jmp disk_status
drd_fail:
        jsr CLRCHN
        lda #2
        jsr CLOSE
        jmp disk_not_present

// rd_byte - CHRIN; rd_st = READST. Returns the byte with flags set.
rd_byte:
        jsr CHRIN
        pha
        jsr READST
        sta rd_st
        pla
        rts

// drd_store - file the line in ln_text as header, entry or free line
drd_store:
        lda dir_line_no
        bne ds_notheader
        ldy #0                  // first line: disk name and id
!:      cpy ln_len
        beq !+
        lda ln_text,y
        sta dir_hdr,y
        iny
        cpy #DE_TEXTMAX
        bne !-
!:      sty dir_hdr_len
        rts
ds_notheader:
        ldy #0                  // a quote means a file entry
!:      cpy ln_len
        beq ds_free
        lda ln_text,y
        cmp #$22
        beq ds_entry
        iny
        bne !-
ds_free:
        lda ln_blocks
        sta dir_free
        lda ln_blocks+1
        sta dir_free+1
        ldy #0
!:      cpy ln_len
        beq !+
        lda ln_text,y
        sta dir_free_text,y
        iny
        cpy #DE_TEXTMAX
        bne !-
!:      sty dir_free_len
        rts
ds_entry:
        lda dir_count
        cmp #DIR_MAX
        bcs ds_done             // full: ignore the rest
        jsr entry_ptr
        ldy #DE_BLOCKS
        lda ln_blocks
        sta (zp_dir),y
        iny
        lda ln_blocks+1
        sta (zp_dir),y
        // name length: up to the second quote
        ldx #1
!:      cpx ln_len
        beq !+
        lda ln_text,x
        cmp #$22
        beq !+
        inx
        bne !-
!:      dex
        txa
        ldy #DE_NAMELEN
        sta (zp_dir),y
        // text
        ldx #0
        ldy #DE_TEXT
!:      cpx ln_len
        beq !+
        cpx #DE_TEXTMAX
        beq !+
        lda ln_text,x
        sta (zp_dir),y
        inx
        iny
        bne !-
!:      txa
        ldy #DE_TEXTLEN
        sta (zp_dir),y
        inc dir_count
ds_done:
        rts

// entry_ptr - A = entry number: zp_dir -> DIR_BUF + A*32
entry_ptr:
        sta zp_dir
        lda #0
        sta zp_dir+1
        .for (var i = 0; i < 5; i++) {
            asl zp_dir
            rol zp_dir+1
        }
        lda zp_dir+1
        clc
        adc #>DIR_BUF
        sta zp_dir+1
        rts

// entry_is_seq - zp_dir = entry: C=1 if its type is SEQ
entry_is_seq:
        ldy #DE_TEXTLEN
        lda (zp_dir),y
        clc
        adc #DE_TEXT - 2
        sta ds_tmp              // last index where "SEQ" can start
        ldy #DE_TEXT
!:      cpy ds_tmp
        bcs eip_no
        lda (zp_dir),y
        cmp #$53                // S
        bne eip_next
        iny
        lda (zp_dir),y
        dey
        cmp #$45                // E
        bne eip_next
        iny
        iny
        lda (zp_dir),y
        dey
        dey
        cmp #$51                // Q
        beq eip_yes
eip_next:
        iny
        bne !-
eip_no: clc
        rts
eip_yes:
        sec
        rts

// entry_take_name - zp_dir = entry: copy its name to file_name
entry_take_name:
        ldy #DE_NAMELEN
        lda (zp_dir),y
        sta file_len
        ldx #0
        ldy #DE_TEXT + 1
!:      cpx file_len
        beq !+
        lda (zp_dir),y
        sta file_name,x
        inx
        iny
        bne !-
!:      rts

// ---------------------------------------------------------------
// name_exists - C=1 if file_name matches an entry (after read_dir)
name_exists:
        lda #0
        sta ne_index
ne_loop:
        lda ne_index
        cmp dir_count
        bcs ne_no
        jsr entry_ptr
        ldy #DE_NAMELEN
        lda (zp_dir),y
        cmp file_len
        bne ne_next
        ldx #0
        ldy #DE_TEXT + 1
!:      cpx file_len
        beq ne_yes
        lda (zp_dir),y
        cmp file_name,x
        bne ne_next
        inx
        iny
        bne !-
ne_next:
        inc ne_index
        jmp ne_loop
ne_no:  clc
        rts
ne_yes: sec
        rts

// ---------------------------------------------------------------
// disk_scratch - send "S0:name" on the command channel
disk_scratch:
        ldx #0
!:      cpx file_len
        beq !+
        lda file_name,x
        sta cmd_buf+3,x
        inx
        bne !-
!:      txa
        clc
        adc #3
        ldx #<cmd_buf
        ldy #>cmd_buf
        jsr SETNAM
        lda #15
        ldx #DEVICE
        ldy #15
        jsr SETLFS
        jsr OPEN
        php
        jsr READST
        sta ds_tmp
        lda #15
        jsr CLOSE
        plp
        bcs !+
        lda ds_tmp
        and #$80
        bne !+
        jmp disk_status
!:      jmp disk_not_present

// ---------------------------------------------------------------
// disk_save - write PIC_SIZE bytes of PIC_BUF to "name,S,W"
disk_save:
        lda #$57                // W
        jsr open_seq
        bcs dsv_rts
        ldx #2
        jsr CHKOUT
        bcs dsv_np
        jsr buf_start
dsv_loop:
        ldy #0
        lda (zp_tmp),y
        jsr CHROUT
        jsr buf_next
        bne dsv_loop
        jsr READST
        sta rd_st
        jsr CLRCHN
        lda #2
        jsr CLOSE
        lda rd_st
        and #$80
        bne dsv_np2
        jmp disk_status
dsv_np: jsr CLRCHN
        lda #2
        jsr CLOSE
dsv_np2:
        jmp disk_not_present
dsv_rts:
        rts

// ---------------------------------------------------------------
// disk_load - read "name,S,R" into PIC_BUF; must be PIC_SIZE bytes
disk_load:
        lda #$52                // R
        jsr open_seq
        bcs dsv_rts
        ldx #2
        jsr CHKIN
        bcs dsv_np
        jsr buf_start
        lda #0
        sta dl_long
dl_loop:
        jsr CHRIN
        ldy buf_left            // room left?
        bne !+
        ldy buf_left+1
        bne !+
        inc dl_long             // more than PIC_SIZE bytes
        jmp dl_end
!:      ldy #0
        sta (zp_tmp),y
        jsr buf_next
        jsr READST
        sta rd_st
        beq dl_loop
dl_end:
        jsr CLRCHN
        lda #2
        jsr CLOSE
        lda rd_st
        and #$80
        bne dsv_np2
        jsr disk_status         // e.g. 62,FILE NOT FOUND
        bcs dsv_rts
        lda dl_long             // exactly PIC_SIZE bytes?
        ora buf_left
        ora buf_left+1
        bne !+
        clc
        rts
!:      lda #<msg_not_picture
        ldx #>msg_not_picture
        jmp set_status

// open_seq - A = $52 (R) or $57 (W): OPEN 2,DEVICE,2,"name,S,<A>".
// Returns C=1 with the message set if the drive is not there.
open_seq:
        sta seq_mode
        ldx #0
!:      cpx file_len
        beq !+
        lda file_name,x
        sta seq_name,x
        inx
        bne !-
!:      lda #$2c                // ,
        sta seq_name,x
        lda #$53                // S
        sta seq_name+1,x
        lda #$2c
        sta seq_name+2,x
        lda seq_mode
        sta seq_name+3,x
        txa
        clc
        adc #4
        ldx #<seq_name
        ldy #>seq_name
        jsr SETNAM
        lda #2
        ldx #DEVICE
        ldy #2
        jsr SETLFS
        jsr OPEN
        bcs !+
        jsr READST
        and #$80
        bne !+
        clc
        rts
!:      lda #2
        jsr CLOSE
        jmp disk_not_present

// buf_start / buf_next - walk zp_tmp over PIC_BUF, PIC_SIZE bytes.
// buf_next returns Z=1 when the last byte has been passed.
buf_start:
        lda #<PIC_BUF
        sta zp_tmp
        lda #>PIC_BUF
        sta zp_tmp+1
        lda #<PIC_SIZE
        sta buf_left
        lda #>PIC_SIZE
        sta buf_left+1
        rts
buf_next:
        inc zp_tmp
        bne !+
        inc zp_tmp+1
!:      lda buf_left
        bne !+
        dec buf_left+1
!:      dec buf_left
        lda buf_left
        ora buf_left+1
        rts

// ---------------------------------------------------------------
.encoding "petscii_upper"
dir_name:           .text "$"
msg_not_present:    .text "DEVICE NOT PRESENT"
                    .byte 0
msg_not_picture:    .text "NOT A PETSCII PICTURE"
                    .byte 0
cmd_buf:            .text "S0:"
                    .fill FNAME_MAX, 0

seq_name:       .fill FNAME_MAX + 4, 0
seq_mode:       .byte 0
buf_left:       .word 0
dl_long:        .byte 0
file_name:      .fill FNAME_MAX, 0
file_len:       .byte 0
status_text:    .fill LN_MAX, 0
status_len:     .byte 0
disk_err:       .byte 0
ds_tmp:         .byte 0
rd_st:          .byte 0
ne_index:       .byte 0

dir_count:      .byte 0
dir_line_no:    .byte 0
dir_hdr:        .fill DE_TEXTMAX, 0
dir_hdr_len:    .byte 0
dir_free:       .word 0
dir_free_text:  .fill DE_TEXTMAX, 0
dir_free_len:   .byte 0
ln_blocks:      .word 0
ln_text:        .fill LN_MAX, 0
ln_len:         .byte 0
