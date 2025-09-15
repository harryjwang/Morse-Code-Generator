;*----------------------------------------------------------------------------
;* Name:    Lab_2_program.s 
;* Purpose: This code template is for Lab 2
;* Author: Eric Praetzel and Rasoul Keshavarzi 
;*----------------------------------------------------------------------------*/
		THUMB 		; Declare THUMB instruction set 
                AREA 		My_code, CODE, READONLY 	; 
                EXPORT 		__MAIN 		; Label __MAIN is used externally q
		ENTRY 
__MAIN
; The following lines are similar to Lab-1 but use an address, in r4, to make it easier.
; Note that one still needs to use the offsets of 0x20 and 0x40 to access the ports
;
; Turn off all LEDs 
		MOV 		R2, #0xC000
		MOV 		R3, #0xB0000000	
		MOV 		R4, #0x0
		MOVT 		R4, #0x2009
		ADD 		R4, R4, R2 		; 0x2009C000 - the base address for dealing with the ports
		STR 		R3, [R4, #0x20]		; Turn off the three LEDs on port 1
		MOV 		R3, #0x0000007C
		STR 		R3, [R4, #0x40] 	; Turn off five LEDs on port 2

ResetLUT
		LDR         R5, =InputLUT            ; assign R5 to the address at label LUT

; Start processing the characters

NextChar
        LDRB        R0, [R5]		; Read a character to convert to Morse Code
        ADD         R5, #1              ; point to next value for number of delays, jump by 1 byte
		TEQ         R0, #0              ; If we hit 0 (null at end of the string) then reset to the start of lookup table
		BNE			ProcessChar	; If we have a character process it
		
							; ONCE HWNST IS BLINKED CODE RETURNS TO THIS POINT WITH R0 = 0 WITH DELAY LOOP ALREADY RUN 3 TIMES, SO WE NEED TO ADD 4 EXTRA OFF BLINK CYCLES

		MOV			R0, #4		; delay 4 extra spaces (7 total) between words (HWNST - 3+4 blinks off -- HWNST)
		BL			DELAY
		BEQ         ResetLUT


ProcessChar	
	BL		CHAR2MORSE	; convert ASCII to Morse pattern in R1
	

LED_OPTIONS

	LSLS	R1, #1				; Shift bits of R1 (bit string for each letter) by one to the letter and get status of it using status register
	BCS		LIGHT_ON			; Branch to LIGHT_ON if the carry bit is set to 1
	BCC		LIGHT_OFF			; Branch to LIGHT_OFF if the carry bit is clear meaning if the carry bit is 0

		
	

;*************************************************************************************************************************************************
;*****************  These are alternate methods to read the bits in the Morse code LUT. You can use them or not **********************************
;************************************************************************************************************************************************* 

;	This is a different way to read the bits in the Morse Code LUT than is in the lab manual.
; 	Choose whichever one you like.
; 
;	First - loop until we have a 1 bit to send  (no code provided)
;
;	This is confusing as we're shifting a 32-bit value left, but the data is ONLY in the lowest 16 bits, so test starting at bit 15 for 1 or 0
;	Then loop thru all of the data bits:
;
;		MOV		R6, #0x8000	; Init R6 with the value for the bit, 15th, which we wish to test
;		LSL		R1, R1, #1	; shift R1 left by 1, store in R1
;		ANDS		R7, R1, R6	; R7 gets R1 AND R6, Zero bit gets set telling us if the bit is 0 or 1
;		BEQ		; branch somewhere it's zero
;		BNE		; branch somewhere - it's not zero
;
;		....  lots of code
;		B 		somewhere in your code! 	; This is the end of the main program 
;
;	Alternate Method #2
; Shifting the data left - makes you walk thru it to the right.  You may find this confusing!
; Instead of shifting data - shift the masking pattern.  Consider this and you may find that
;   there is a much easier way to detect that all data has been dealt with.
;
;		LSR		R6, #1		; shift the mask 1 bit to the right
;		ANDS		R7, R1, R6	; R7 gets R1 AND R6, Zero bit gets set telling us if the bit is 0 or 1
;
;
;	Alternate Method #3
; All of the above methods do not use the shift operation properly.
; In the shift operation the bit which is being lost, or pushed off of the register,
; "falls" into the C flag - then one can BCC (Branch Carry Clear) or BCS (Branch Carry Set)
; This method works very well when coupled with an instruction which counts the number 
;  of leading zeros (CLZ) and a shift left operation to remove those leading zeros.

;*************************************************************************************************************************************************
;
;
; Subroutines
;
;			convert ASCII character to Morse pattern
;			pass ASCII character in R0, output in R1
;			index into MorseLuT must be by steps of 2 bytes
CHAR2MORSE	STMFD		R13!,{R14}	; push Link Register (return address) on stack
		;
		;... add code here to convert the ASCII to an index (subtract 41) and lookup the Morse patter in the Lookup Table
		push	{R2-R9}

	SUB		R0, #0x41				; subtract #0x41 from register 0 (stores character address) to get the index of the character in MorseLUT "array"
		
	LDR		R6, =MorseLUT			; stores the address location of MorseLUT in register 6
	MOV		R8, #2					; stores value of 2 that is used to multiply with index of character in MorseLUT "array"
	MUL		R7, R0, R8			
	
	LDRH	R1, [R6, R7]			; load the value in MorseLUT with offset of the character index into register one as a halfword (with zero extended into a 32 bit word)	
	
	CLZ		R2, R1					; counts the number of leading zeros in the bit string in register 1 and stores that value in register 2
	LSL		R1, R2					; left shifts the bit string in register 1 by the number of leading zeros (value stored in register 2)
	
	pop 	{R2-R9}					; pop the values of R2 to R9 back to restore the original value
	
		
	LDMFD		R13!,{R15}	; restore LR to R15 the Program Counter to return	
	
	BX		LR				; Break out of subroutine
	
LIGHT_ON
	
	BL LED_ON				; Go to LED_ON subroutine
	MOV R0, #1				; set the value of register 0 to 1
	BL DELAY				; call the subroutine DELAY with the value of R0 being 1
	B NULLCHAR				; branch to NULLCHAR

LIGHT_OFF
	
	BL LED_OFF			; Go to LED_OFF subroutine
	MOV R0, #1			; set the value of register 0 to 1
	BL DELAY			; call the subroutine DELAY with the value of R0 being 1
	B NULLCHAR			; branch to NULLCHA
	
NULLCHAR

	CMP R1, #0			; Compare the bit string to 0 to check whether or not there are still bits remaining in the bit string
	BEQ BigDelay		; If the bit string is empty (NULL) then run the bigDelay (3 blink break in between letters)
	B LED_OPTIONS		; If not NULL (empty) then go back to the LED_OPTIONS in order to determine the next state of the blinking
	
BigDelay
		
	BL LED_OFF			; if the bigDelay is called we first go to LED_OFF subroutine to turn the LEDS all off
	MOV R0, #3			; set value of register 0 to 3 (3 cycles of "break")
	BL DELAY			; call subroutine DELAY and run the delay with R0 = 3 (3 cycles of break)
	B NextChar			; once the delay is done, we branch to NextChar to get the next character we want (HWNST)

; Turn the LED on, but deal with the stack in a simpler way
; NOTE: This method of returning from subroutine (BX  LR) does NOT work if subroutines are nested!!
;
LED_ON 	   	push 		{R3-R4}		; preserve R3 and R4 on the R13 stack
		;... insert your code here
		MOV			R3, #0x0000
		MOVT 		R3, #0xA000			; store value that turns leds on (#0xA0000000) in R3
		MOV			R4, #0xC020
		MOVT		R4, #0x2009			; store address value that corresponds P1.28
		
		STR			R3, [R4]			; store value (R3) to the address of P1.28 pin to turn the LED ON
		
		pop 		{R3-R4}
		
		BX			LR
		; branch to the address in the Link Register.  Ie return to the caller

; Turn the LED off, but deal with the stack in the proper way
; the Link register gets pushed onto the stack so that subroutines can be nested
;
LED_OFF	   	STMFD		R13!,{R3, R14}	; push R3 and Link Register (return address) on stack
		;... insert your code here
		MOV 		R3, #0x0000
		MOVT 		R3, #0xB000			; store the value that turns LEDS OFF
		MOV			R4, #0xC020
		MOVT		R4, #0x2009			; store the address that correlates with P1.28 pin
		
		STR			R3, [R4]			; store the value (R3) to the address of P1.28 pin to turn the LED OFF

		LDMFD		R13!,{R3, R14}	; restore R3 and LR to R15 the Program Counter to return
		
		BX			LR

;	Delay 500ms * R0 times
;	Use the delay loop from Lab-1 but loop R0 times around

;
DELAY			STMFD		R13!,{R2, R14}

	MOV 	R6, #0x2C2B 		; Initialize R0 lower word for countdown
	MOVT	R6, #0x000A 		
	MUL 	R6, R6, R0			; Multiply the hex for a single cycle of delay by the number of delays we want (depends on whether it's small or big delay)
	
loop	
	SUBS	R6, #1				; subtract one from the countdown register and set status
	BGT		loop				; if value of R6 is greater than 0, run the loop again (keep decrementing)
	
	LDMFD		R13!,{R2, R14}
	
	BX 		LR


;
; Data used in the program
; DCB is Define Constant Byte size
; DCW is Define Constant Word (16-bit) size
; EQU is EQUate or assign a value.  This takes no memory but instead of typing the same address in many places one can just use an EQU
;
		ALIGN				; make sure things fall on word addresses

; One way to provide a data to convert to Morse code is to use a string in memory.
; Simply read bytes of the string until the NULL or "0" is hit.  This makes it very easy to loop until done.
;
InputLUT	DCB		"HWNST", 0	; strings must be stored, and read, as BYTES -> store the initials of partners (Harry Wang and Neil Schdeva) along with extra letter "T"

		ALIGN				; make sure things fall on word addresses
MorseLUT 
		DCW 	0x17, 0x1D5, 0x75D, 0x75 	; A, B, C, D
		DCW 	0x1, 0x15D, 0x1DD, 0x55 	; E, F, G, H
		DCW 	0x5, 0x1777, 0x1D7, 0x175 	; I, J, K, L
		DCW 	0x77, 0x1D, 0x777, 0x5DD 	; M, N, O, P
		DCW 	0x1DD7, 0x5D, 0x15, 0x7 	; Q, R, S, T
		DCW 	0x57, 0x157, 0x177, 0x757 	; U, V, W, X
		DCW 	0x1D77, 0x775 			; Y, Z

; One can also define an address using the EQUate directive
;
LED_PORT_ADR	EQU	0x2009c000	; Base address of the memory that controls I/O like LEDs

		END 
