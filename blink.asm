;***************************************************************************
;  FILE_NAME: blink.asm
;
;  BOARD:    W65C134SXB - Western Design Center
;  CPU:      W65C134S (W65C02S core @ 3.6864 MHz)
;
;  DESCRIPTION:
;    Prints "Hello, World!" via the monitor ROM UART routines,
;    then runs a binary LED counter on Port 3 upper nibble (P3[7:4])
;    stepping through 16 patterns with a software delay between each.
;
;    Port 3 I/O registers (internal zero-page):
;      PD3  = $0003   Port 3 Data Register       (R/W pin state)
;      PCS3 = $0007   Port 3 Chip-Select/Dir Reg ($F0 => upper nibble = outputs)
;
;  HOW TO RUN (via EasySXB / WDCMON):
;    1. Build with mkblink.bat
;    2. In EasySXB: load blink.hex, then type:  JSR 2000
;    3. LEDs cycle through 16 patterns.  Reset board to stop.
;
;  NOTE ON VECTOR TABLE:
;    This program is loaded into SRAM and called via JSR from the monitor.
;    The monitor ROM owns the real hardware vectors, so we do NOT place
;    a vector table at $FFD0.  The DW entries below are documentation
;    only and live in SRAM right after the code — exactly as WDC's own
;    LEDCS03 demo does it.
;
;  AUTHOR:  kc4ums / Claude Code  (2026-03-04)
;***************************************************************************

        IF  USING_134
        ELSE
            EXIT "Assemble with: WDC02AS -g -l -DUSING_134 blink.asm"
        ENDIF

        CHIP  65C02
        LONGI OFF
        LONGA OFF

;---------------------------------------------------------------------------
; Monitor ROM subroutine vectors  (W65C134S internal ROM)
;---------------------------------------------------------------------------
OUTCH   EQU $F00F       ; output char in A to UART (7-bit ASCII)
CRLF    EQU $F012       ; output CR + LF
PRTSTR  EQU $F01E       ; print string: A=addr-lo, X=addr-hi, Y=length

;---------------------------------------------------------------------------
; Port 3 internal I/O registers  (zero-page addresses, W65C134S)
;---------------------------------------------------------------------------
PD3     EQU $0003       ; Port 3 Data Register
PCS3    EQU $0007       ; Port 3 Direction / Chip-Select Register

;---------------------------------------------------------------------------
; Zero-page variable addresses — defined as EQU (no DS / no extra ORG)
;---------------------------------------------------------------------------
CNT     EQU $10         ; current LED pattern byte
DLY_L   EQU $11         ; delay counter — low byte
DLY_H   EQU $12         ; delay counter — high byte
OUTER   EQU $13         ; outer delay loop counter

;---------------------------------------------------------------------------
; Delay constants
;   Inner loop body is ~5 cycles @ 3.6864 MHz
;   $5B8D (23437) iterations * 5 cycles = ~117 000 cycles  (~31.8 ms)
;   Outer repeat x8  =>  ~254 ms between LED steps
;---------------------------------------------------------------------------
DELAY_LO  EQU $8D
DELAY_HI  EQU $5B
OUTER_CNT EQU $08

;===========================================================================
;  Program — loads into SRAM starting at $2000
;===========================================================================
        ORG $2000

;--- Initialisation --------------------------------------------------------
START:
        SEI                     ; mask interrupts during setup
        CLD                     ; clear decimal mode

        LDX  #$FF               ; initialise stack pointer
        TXS

        ; Port 3 upper nibble -> outputs
        LDA  #$F0
        STA  PCS3               ; P3[7:4] = outputs

        ; Seed LED counter at $00
        LDA  #$00
        STA  CNT

        CLI                     ; re-enable interrupts

        ; Print "Hello, World!" once at startup
        LDA  #<HELLO            ; low byte of string address
        LDX  #>HELLO            ; high byte of string address
        LDY  #HELLO_LEN         ; string length
        JSR  PRTSTR             ; call monitor ROM print routine
        JSR  CRLF               ; newline after message

;--- Main loop (runs forever) ----------------------------------------------
LOOP:
        LDA  CNT
        STA  PD3                ; update LEDs

        JSR  DELAY

        LDA  CNT
        CLC
        ADC  #$10               ; next pattern (upper-nibble step)
        STA  CNT

        BRA  LOOP               ; 65C02 branch-always

;===========================================================================
;  DELAY subroutine  (~254 ms @ 3.6864 MHz)
;===========================================================================
DELAY:
        PHA

        LDA  #OUTER_CNT
        STA  OUTER

DELAY_OUTER:
        LDA  #DELAY_LO
        STA  DLY_L
        LDA  #DELAY_HI
        STA  DLY_H

DELAY_INNER:
        LDA  DLY_L
        BNE  SKIP_HI            ; skip high-byte decrement if low != 0
        DEC  DLY_H
SKIP_HI:
        DEC  DLY_L
        LDA  DLY_L
        ORA  DLY_H
        BNE  DELAY_INNER        ; loop until DLY_H:DLY_L == 0

        DEC  OUTER
        BNE  DELAY_OUTER

        PLA
        RTS

;===========================================================================
;  Stub interrupt handlers
;===========================================================================
BADVEC:
        PHA
        LDA  #$FF
        PLA
        RTI

IRQBRK:
        PHA
        PLA
        RTI

;===========================================================================
;  String data
;===========================================================================
HELLO:
        DB  "Hello, World!"
HELLO_LEN EQU *-HELLO          ; assembler computes length automatically

;===========================================================================
;  W65C134S vector table (documentation / SRAM copy only — NOT at $FFD0)
;  The monitor ROM owns real vectors.  These DW entries sit in SRAM
;  directly after the code, matching WDC's own example convention.
;===========================================================================
        DW  BADVEC      ; PE44  - Positive Edge Interrupt
        DW  BADVEC      ; PE45  - Positive Edge Interrupt
        DW  BADVEC      ; NE46  - Negative Edge Interrupt
        DW  BADVEC      ; NE47  - Negative Edge Interrupt
        DW  BADVEC      ; PE50  - Positive Edge Interrupt
        DW  BADVEC      ; PE51  - Positive Edge Interrupt
        DW  BADVEC      ; NE52  - Negative Edge Interrupt
        DW  BADVEC      ; NE53  - Negative Edge Interrupt
        DW  BADVEC      ; Reserved
        DW  BADVEC      ; Reserved
        DW  BADVEC      ; IRQAT  - Timer A / TXD Interrupt
        DW  BADVEC      ; IRQAR  - TXD Interrupt
        DW  BADVEC      ; IRQSIB - SIB Interrupt
        DW  BADVEC      ; PE54  - Positive Edge Interrupt
        DW  BADVEC      ; PE55  - Positive Edge Interrupt
        DW  BADVEC      ; PE56  - Positive Edge Interrupt
        DW  BADVEC      ; NE57  - Negative Edge Interrupt
        DW  BADVEC      ; IRQT1 - Timer 1 Interrupt
        DW  BADVEC      ; IRQT2 - Timer 2 Interrupt
        DW  BADVEC      ; IRQ1  - IRQ1 Interrupt
        DW  BADVEC      ; IRQ2  - IRQ2 Interrupt
        DW  BADVEC      ; NMI
        DW  START       ; RESET
        DW  IRQBRK      ; IRQ/BRK

        END
