extrn ExitProcess : proc
extrn GetStdHandle : proc
extrn SetStdHandle : proc
extrn CloseHandle : proc
extrn WriteConsoleA : proc
extrn Sleep : proc
extrn FillConsoleOutputCharacterA : proc
extrn WriteConsoleOutputAttribute : proc
extrn GetConsoleScreenBufferInfo : proc
extrn GetNumberOfConsoleInputEvents : proc
extrn ReadConsoleInputA : proc
extrn SetConsoleCursorPosition : proc
extern clearScreen : proc
extern writeCharacters : proc
extern fillCharacters : proc
extern handleInput : proc
extern getRandomNumber : proc

;
; Structs and Unions for functions
;

coord STRUCT
	X WORD ?
	Y WORD ?
coord ENDS

smallRect STRUCT
	Left WORD ?
	Top WORD ?
	Right WORD ?
	Bottom WORD ?
smallRect ENDS

consoleScreenBufferInfo STRUCT
	dwSize coord <>
	dwCursorPosition coord <>
	wAttributes WORD ?
	srWindow smallRect <>
	dwMaximumWindowSize coord <>
consoleScreenBufferInfo ENDS

entity STRUCT
	position coord <>
	charVal DWORD ?		; Made this a DWORD to make the whole struct of QWORD size
entity ENDS

wall STRUCT
	position coord <>
	charVal BYTE ?
	wallLength WORD ?   ; Made this a WORD to make the whole struct of QWORD size
	isVertical BYTE ?
wall ENDS


;
; MACROS
;

; CATION: You can only use one macro with labels in a given function
testPlayerCollisionAtPoint MACRO dest, playerX, playerY, otherX, otherY
    movzx rcx, playerX
    movzx rdx, otherX
	cmp rcx, rdx
	jne notEqual

	movzx rcx, playerY
	movzx rdx, otherY
	cmp rcx, rdx
	jne notEqual

	mov BYTE PTR dest, 1
	jmp exit

	notEqual:
		mov BYTE PTR dest, 0

	exit:
ENDM

writeGameScreenText MACRO dest, stdHandle, message, textLength, writtenChars
	mov rcx, stdHandle
	lea rdx, message
	mov r8, textLength
	lea r9, writtenChars
	push 0
	call WriteConsoleA
	add rsp, 8
ENDM


;
; Data
;

.DATA
	;Console stuff
stdHandleOutput QWORD ?
stdHandleInput QWORD ?
consoleInfo consoleScreenBufferInfo <>
topLeft coord <0, 0>
charsWritten DWORD ?
recordsRead DWORD ?

	;Player and enemy stuff
player entity <<1, 3>, 'x'>
enemies entity <<59, 3>, 'S'>, <<59, 4>, 'S'>, <<59, 5>, 'S'>, <<59, 6>, 'S'>, <<59, 7>, 'S'>
enemies_len = (($ - enemies) / entity)
entitySize = entity
tempEnemy entity <>
enemyIndex BYTE ?
enemyResetWallX WORD 0
enemyResetToWallX WORD 59
enemyResetYMin DWORD 1
enemyResetYMax DWORD 9
playerWinX WORD 59

	;Wall stuff
walls wall <<0, 0>, '|', 11, 1>, <<1, 10>, '=', 59, 0>, <<59, 1>, '#', 9, 1>, <<1, 0>, '=', 59, 0>
walls_len = (($ - walls) / wall)
wallsSize = wall
tempWall wall <>
loopWallIndex BYTE ?

	;Extra collision stuff
tempCoord coord <>
tempPlayer entity <>
tempCollisionCoord coord <>

	;Game state stuff
gameOver BYTE 0
gameOverMessage BYTE "OOOOOOOPS GAME OVER!!!!!!!!!!", 0
gameOverTextLength = ($ - gameOverMessage)
gameWon BYTE 0
gameWonMessage BYTE "YIIIPPEEEE YOU WOOOOON!!!!!!!!!", 0
gameWonTextLength = ($ - gameWonMessage)


;
; Code
;

.CODE
runGame PROC				; Main game loop
	mov rcx, -10			   ; request STD_INPUT_HANDLE (-10)
	call GetStdHandle		   ; call WinAPI to get console handle
	mov stdHandleInput, rax    ; save stdHandl

	mov rcx, -11               ; request STD_OUTPUT_HANDLE (-11)
	call GetStdHandle          ; call WinAPI to get console handle
	mov stdHandleOutput, rax   ; save stdHandl

	gameLoop:
		call _refreshScreen

		cmp gameWon, 0
		jne gameWonScreen

		cmp gameOver, 0
		jne gameOverScreen

		gameUpdatingAndRendering:
			call _updateEnemies
			call _drawEnemies
			call _drawWalls
			call _drawPlayer
			jmp userInput

		gameOverScreen:
			writeGameScreenText rax, stdHandleOutput, gameOverMessage, gameOverTextLength, charsWritten
			jmp userInput

		gameWonScreen:
			writeGameScreenText rax, stdHandleOutput, gameWonMessage, gameWonTextLength, charsWritten

		userInput:
			mov rcx, stdHandleInput
			lea rdx, player
			call handleInput

		mov rcx, 16
		call Sleep
		jmp gameLoop
	
	mov rcx, stdHandleOutput
	call CloseHandle

	mov rcx, stdHandleInput
	;call CloseHandle

	xor rcx, rcx
	call ExitProcess
runGame ENDP

_refreshScreen PROC
	push rbp							; Stores and sets stack frame
	sub rsp, 20h						; Sets up shadow space
	lea rbp, [rsp + 20h]				; Loads new stack frame 

	mov rcx, stdHandleOutput			; STD_OUPUT_HANDLE
	lea rdx, QWORD PTR consoleInfo		; ConsoleInfo reference
	call GetConsoleScreenBufferInfo

	movzx r8, consoleInfo.dwSize.X
	movzx rax, consoleInfo.dwSize.Y
	mul r8

	mov rcx, stdHandleOutput			; STD_OUPUT_HANDLE
	mov rdx, ' '				        ; Char to write
	mov r8, rax						    ; Number of chars to write
	mov r9d, topLeft					; Location to write (coord struct)
	lea rbx, charsWritten				; Address to number of chars written
	push rbx
	call fillCharacters
	add rsp, 8

	; There is something strange with this still
	; mov rcx, stdHandleOutput
	; mov rdx, ' '
	; mov r8, rax
	; mov r9d, topLeft
	; lea rbx, charsWritten
	; push rbx
	; call FillConsoleOutputCharacterA
	; add rsp, 8

	; The other way to clear here
	; mov rcx, stdHandleOutput		    
	; lea rdx, charsWritten			 
	; call clearScreen

	mov rcx, stdHandleOutput		
	mov rdx, QWORD PTR topLeft
	call SetConsoleCursorPosition		; Resets curser in case WriteConsoleA is called

	lea rsp, [rbp]		; Clears shadow space
	pop rbp				; Restores previous stack frame
	ret
_refreshScreen ENDP

_drawPlayer PROC
	push rbp							; Stores and sets stack frame
	sub rsp, 20h						; Sets up shadow space
	lea rbp, [rsp + 20h]				; Loads new stack frame 

	mov rcx, stdHandleOutput				
	mov edx, player.charVal				      
	mov r8, 1						   
	mov r9d, player.position					
	lea rbx, charsWritten				
	push rbx
	call fillCharacters
	add rsp, 8

	mov ax, player.position.X
	cmp ax, playerWinX
	jb notWon
	
	mov gameWon, 1						; If the player makes it to the specified X cord then they win

	notWon:

	lea rsp, [rbp]		; Clears shadow space
	pop rbp				; Restores previous stack frame
	ret
_drawPlayer ENDP

_updateEnemies PROC
	push rbp							; Stores and sets stack frame
	sub rsp, 20h						; Sets up shadow space
	lea rbp, [rsp + 20h]				; Loads new stack frame 

	mov rbx, enemies_len
	runThroughEnemies:
		dec rbx
		mov rdx, rbx
		mov rax, entitySize
		mul rdx
		mov r15, rax

		lea rsi, QWORD PTR [enemies] 
		mov rdx, [rsi + r15]
		mov tempEnemy, rdx
		sub WORD PTR tempEnemy.position.X, 1	; Moves enemies to the left by 1

		mov di, tempEnemy.position.X
		cmp di, enemyResetWallX
		ja noReset

		mov di, enemyResetToWallX
		mov tempEnemy.position.X, di			; Resets X cord of enemies

		mov ecx, enemyResetYMin
		mov edx, enemyResetYMax
		call getRandomNumber					; Gets random number for new Y cord

		mov tempEnemy.position.Y, ax			; Resets Y cord of enemies to random number

		noReset:

		mov rdx, QWORD PTR tempEnemy
		mov [rsi + r15], rdx

			; Tests player collision with MACRO for enemies
		testPlayerCollisionAtPoint al, player.position.X, player.position.Y, tempEnemy.position.X, tempEnemy.position.Y
		
		cmp rax, 0
		je noEnemyGameOver
		mov gameOver, al						; Sets game over to true a collision happened

		noEnemyGameOver:

		cmp rbx, 0
		ja runThroughEnemies
	
	lea rsp, [rbp]			; Clears shadow space
	pop rbp					; Restores previous stack frame
	ret
_updateEnemies ENDP

_drawEnemies PROC
	push rbp									; Stores and sets stack frame
	sub rsp, 20h								; Sets up shadow space
	lea rbp, [rsp + 20h]						; Loads new stack frame 

	mov rbx, enemies_len
	runThroughEnemies:
		dec rbx
		mov r10, rbx
		mov rax, entitySize
		mul r10

		lea rdi, QWORD PTR [enemies] 
		mov r10, [rdi + rax]
		mov QWORD PTR tempEnemy, r10

		mov rcx, stdHandleOutput					
		mov edx, tempEnemy.charVal				      
		mov r8, 1						   
		mov r9d, tempEnemy.position					
		lea r10, charsWritten			
		push r10
		call fillCharacters
		add rsp, 8

		cmp rbx, 0
		ja runThroughEnemies

	lea rsp, [rbp]		; Clears shadow space
	pop rbp				; Restores previous stack frame
	ret
_drawEnemies ENDP

_drawWalls PROC
	push rbp								; Stores and sets stack frame
	sub rsp, 20h							; Sets up shadow space
	lea rbp, [rsp + 20h]				    ; Loads new stack frame 

	mov rbx, walls_len
	runThroughWalls:
		mov r10, rbx
		dec r10
		mov rax, wallsSize
		mul r10

		lea rdi, QWORD PTR [walls] 
		mov r10, [rdi + rax]
		mov tempWall, r10

		cmp tempWall.isVertical, 0
		jnz drawVerticalWall

		mov rcx, stdHandleOutput				
		movzx rdx, tempWall.charVal				    
		movzx r8, tempWall.wallLength					
		mov r9d, tempWall.position					
		lea r10, charsWritten				
		push r10
		call fillCharacters
		add rsp, 8

		mov rcx, player
		mov edx, tempWall.position
		movzx r8, tempWall.wallLength
		mov r9, 1
		call _testPlayerCollisionWithRect				; Gets if a collision with the player happened for horizontal wall
		
		cmp rax, 0
		je noGameOver
		mov gameOver, al								; Sets game over to true a collision happened

		noGameOver:

		jmp done

		drawVerticalWall:
			mov loopWallIndex, bl
			mov ebx, tempWall.position
			mov DWORD PTR tempCoord, ebx
			movzx rbx, tempWall.wallLength

			runThroughVerticalSegments:
				dec rbx

				mov rcx, stdHandleOutput					
				movzx rdx, tempWall.charVal				       
				mov r8, 1						  
				mov r9d, tempCoord					
				lea r10, charsWritten	
				push r10
				call fillCharacters
				add rsp, 8

				add tempCoord.Y, 1						; Updates cord to draw new wall char

				cmp rbx, 0
				ja runThroughVerticalSegments

			mov rcx, player
			mov edx, tempWall.position
			mov r8, 1
			movzx r9, tempWall.wallLength
			call _testPlayerCollisionWithRect			; Gets if a collision with the player happened for vertical wall
		
			cmp rax, 0
			je noGameOverVWall
			mov gameOver, al							; Sets game over to true a collision happened

			noGameOverVWall:

			movzx rbx, loopWallIndex					; Restores first loop counter

		done:

		dec rbx
		cmp rbx, 0
		ja runThroughWalls

	lea rsp, [rbp]		; Clears shadow space
	pop rbp			    ; Restores previous stack frame
	ret
_drawWalls ENDP

_testPlayerCollisionWithRect PROC
	push rbp								; Stores and sets stack frame
	sub rsp, 20h							; Sets up shadow space
	lea rbp, [rsp + 20h]					; Loads new stack frame 

	mov QWORD PTR tempPlayer, rcx
	mov tempCollisionCoord, edx

	;Coords act as top left of "rect" and this tests to see if the player is in the rect of the other thing
	movzx rcx, tempPlayer.position.X 
	movzx rdx, tempCollisionCoord.X
	cmp rcx, rdx							; Tests left side
	jb notColliding

	add rdx, r8
	cmp rcx, rdx							; Tests right side
	jae notColliding

	movzx rcx, tempPlayer.position.Y
	movzx rdx, tempCollisionCoord.Y
	cmp rcx, rdx							; Tests top side
	jb notColliding

	add rdx, r9
	cmp rcx, rdx							; Tests bottom side
	jae notColliding

	mov rax, 1
	jmp finished

	notColliding:
		mov rax, 0

	finished:

	lea rsp, [rbp]		; Clears shadow space
	pop rbp				; Restores previous stack frame
	ret
_testPlayerCollisionWithRect ENDP

END



































;
; The scrapped code section
;

uCharU UNION
    UnicodeChar BYTE ?
    AsciiChar BYTE ?
uCharU ENDS

KEY_EVENT_RECORD STRUCT 
  bKeyDown BYTE ?
  wRepeatCount WORD ?
  wVirtualKeyCode WORD ?
  wVirtualScanCode WORD ?
  uChar uCharU <>
  dwControlKeyState DWORD ?
KEY_EVENT_RECORD ENDS

MOUSE_EVENT_RECORD STRUCT
	dwMousePosition COORD <>
    dwButtonState DWORD ?
    dwControlKeyState DWORD ?
    dwEventFlags DWORD ?
MOUSE_EVENT_RECORD ENDS

WINDOW_BUFFER_SIZE_RECORD STRUCT
    dwSize COORD <>
WINDOW_BUFFER_SIZE_RECORD ENDS

MENU_EVENT_RECORD STRUCT
    dwCommandId WORD ?
MENU_EVENT_RECORD ENDS

FOCUS_EVENT_RECORD STRUCT
    bSetFocus BYTE ?
FOCUS_EVENT_RECORD ENDS

EventU UNION
    KeyEvent KEY_EVENT_RECORD <>
    MouseEvent MOUSE_EVENT_RECORD <>
    WindowBufferSizeEvent WINDOW_BUFFER_SIZE_RECORD <>
    MenuEvent MENU_EVENT_RECORD <>
    FocusEvent FOCUS_EVENT_RECORD <>
EventU ENDS

inputRecord STRUCT
  EventType WORD ?
  Event EventU <>
inputRecord ENDS



; This was scrapped because iterating through the input struct was too much of a 
; hastle (specifically I could not find out how to pass an array of inputRecords 
; properly)
_handlePlayerInput PROC
	push rbp				; Stores and sets stack frame
	sub rsp, 20h			; Sets up shadow space
	lea rbp, [rsp + 20h]    ; Loads new stack frame

	mov rcx, stdHandleInput
	lea rdx, recordsRead
	call GetNumberOfConsoleInputEvents
	cmp recordsRead, 0
	jz done

	mov rcx, stdHandleInput
	lea rdx, [inputBuffer]
	mov r8, 128
	lea r9, recordsRead
	call ReadConsoleInputA

	lea rdi, inputBuffer
	runThroughEvents:
		dec recordsRead

		mov ecx, recordsRead
		mov eax, inputBufferSize
		mul ecx

		;mov inputBuffert, [rdi]

		mov cx, inputBuffer.EventType

		cmp recordsRead, 0
		ja runThroughEvents

	done:

	lea rsp, [rbp]		    ; Clears shadow space
	pop rbp					;Restores previous stack frame
	ret
_handlePlayerInput ENDP