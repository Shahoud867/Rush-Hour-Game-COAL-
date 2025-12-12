; =========================================================================
; Rush Hour Taxi Game - COAL Lab Semester Project (Fall 2025)
; Developed by Shahoud (i232515)
; =========================================================================
.686
.model flat, stdcall
.stack 4096

INCLUDE Irvine32.inc

; Windows API Prototype
Beep PROTO, dwFreq:DWORD, dwDuration:DWORD

.data
; ============ PHASE 1 VARIABLES ============
; Leaderboard structure definition
LeaderboardEntry STRUCT
    playerName BYTE 32 DUP(?)
    score DWORD ?
    date BYTE 8 DUP(?)
LeaderboardEntry ENDS

; Global variables
g_Leaderboard LeaderboardEntry 10 DUP(<>)
g_PlayerName BYTE 32 DUP(?)
g_TaxiColor DWORD ?  ; 1=Red, 2=Yellow
g_FileHandle DWORD ?
g_MenuChoice DWORD ?
g_Difficulty DWORD 2  ; 1=Easy, 2=Medium, 3=Hard

; Messages
FILE_NOT_FOUND_MSG BYTE "Error: highscores.txt not found. Initializing...", 0
CORRUPT_FILE_MSG BYTE "Error: Corrupt file size.", 0
SAVE_ERROR_MSG BYTE "CRITICAL ERROR: Cannot save highscores. Check permissions.", 0
WRITE_ERROR_MSG BYTE "CRITICAL ERROR: Save operation failed mid-write.", 0
INVALID_CHOICE_MSG BYTE "Invalid choice. Enter 1-6.", 0
PROMPT_MSG BYTE "Enter your choice (1-6): ", 0
NAME_PROMPT BYTE "Enter your name (max 31 chars): ", 0
COLOR_PROMPT BYTE "Choose taxi color (1=Red, 2=Yellow, 3=Random): ", 0
INVALID_COLOR_MSG BYTE "Invalid color. Enter 1, 2 or 3.", 0
GAME_INFO_MSG BYTE "Player: ", 0
TAXI_INFO_MSG BYTE " | Taxi: ", 0
RED_TAXI_MSG BYTE "Red", 0
YELLOW_TAXI_MSG BYTE "Yellow", 0
CONTROLS_MSG BYTE "Controls: W/A/S/D to move, SPACE to pickup/drop, P to pause, J to save", 0
GAME_TITLE_MSG BYTE "RUSH HOUR TAXI GAME", 0
PAUSE_MSG BYTE "PAUSED - Press P to resume", 0
DEBUG_BOUNDARY_MSG BYTE "Boundary hit!", 0
SCORE_MSG BYTE "Score: ", 0
PICKUP_MSG BYTE "Passenger picked up! +10", 0
DROPOFF_MSG BYTE "Passenger delivered! +10", 0
OBSTACLE_HIT_MSG BYTE "Hit obstacle! ", 0
CAR_HIT_MSG BYTE "Hit NPC car! ", 0
PASSENGER_HIT_MSG BYTE "Hit passenger! -5", 0
BONUS_MSG BYTE "Bonus collected! +10", 0
SAVE_SUCCESS_MSG BYTE "Game saved successfully!", 0
LOAD_SUCCESS_MSG BYTE "Game loaded successfully!", 0
SAVE_FAILED_MSG BYTE "Save failed!", 0
LOAD_FAILED_MSG BYTE "Load failed or no save file!", 0
DIFFICULTY_TITLE BYTE "=== DIFFICULTY SELECTION ===", 13, 10, 13, 10
                BYTE "1. Easy (Slow NPCs)", 13, 10
                BYTE "2. Medium (Normal NPCs)", 13, 10
                BYTE "3. Hard (Fast NPCs)", 13, 10, 13, 10
                BYTE "Current: ", 0
DIFFICULTY_PROMPT BYTE "Choose difficulty (1-3): ", 0
EASY_MSG BYTE "Easy", 0
MEDIUM_MSG BYTE "Medium", 0
HARD_MSG BYTE "Hard", 0

; Menu display
MENU_TITLE BYTE "==================================", 13, 10
          BYTE "     RUSH HOUR TAXI GAME", 13, 10
          BYTE "==================================", 13, 10, 13, 10
          BYTE "1. Start New Game", 13, 10
          BYTE "2. Continue Game", 13, 10
          BYTE "3. Change Difficulty Level", 13, 10
          BYTE "4. View Leaderboard", 13, 10
          BYTE "5. Read Instructions", 13, 10
          BYTE "6. Exit", 13, 10, 13, 10, 0

; File names
HIGHSCORES_FILE BYTE "highscores.txt", 0
SAVEGAME_FILE BYTE "savegame.dat", 0

; Instructions and leaderboard text
INSTRUCTIONS_TITLE BYTE "=== GAME INSTRUCTIONS ===", 13, 10, 13, 10, 0
INSTRUCTIONS_TEXT BYTE "CONTROLS:", 13, 10
                 BYTE "W/A/S/D - Move taxi", 13, 10
                 BYTE "SPACE - Pick up/Drop off passengers", 13, 10
                 BYTE "P - Pause/Resume", 13, 10
                 BYTE "J - Save game", 13, 10
                 BYTE "ESC - Exit to menu", 13, 10, 13, 10
                 BYTE "LEGEND:", 13, 10
                 BYTE "@ - Taxi  # - Buildings  . - Roads", 13, 10
                 BYTE "P - Passengers  D - Destinations", 13, 10
                 BYTE "C - NPC Cars  X - Obstacles  B - Bonus", 13, 10, 13, 10
                 BYTE "SCORING:", 13, 10
                 BYTE "Pickup + Dropoff = +10 points", 13, 10
                 BYTE "Bonus item = +10 points", 13, 10
                 BYTE "Hit passenger = -5 points", 13, 10
                 BYTE "Red taxi: obstacle -2, car -3", 13, 10
                 BYTE "Yellow taxi: obstacle -4, car -2", 13, 10, 13, 10, 0
CONTINUE_MSG BYTE "Press any key to continue...", 0
LEADERBOARD_TITLE BYTE "=== TOP 10 LEADERBOARD ===", 13, 10, 13, 10, 0
RANK_MSG BYTE ". ", 0
SCORE_SEPARATOR BYTE " - ", 0
EMPTY_SLOT_MSG BYTE "(empty)", 0

; ============ PHASE 2 VARIABLES ============
; Color constants
COLOR_WHITE_ON_BLACK = 15
COLOR_RED_ON_BLACK = 12
COLOR_GREEN_ON_BLACK = 10
COLOR_YELLOW_ON_BLACK = 14
COLOR_BLUE_ON_BLACK = 9
COLOR_GRAY_ON_BLACK = 8

; Board variables
g_BoardMatrix BYTE 400 DUP(?)  ; 20x20 board matrix
g_TaxiPosX DWORD 0
g_TaxiPosY DWORD 0

; ============ PHASE 3 VARIABLES ============
; Loop Control
g_FrameCounter DWORD 0
GAME_CYCLE_DELAY EQU 50

; Movement
g_DeltaX SBYTE 0
g_DeltaY SBYTE 0
g_TaxiSpeed DWORD 3  ; Movement frequency (lower = faster)

; Game State
g_GamePaused BYTE 0  ; 0=running, 1=paused
g_GameMode DWORD 1   ; 1=Career, 2=Time, 3=Endless
g_TimeRemaining DWORD 60000 ; ms remaining for Time Mode
g_TargetPassengers DWORD 5  ; Passengers to deliver for Career Mode
g_LastTick DWORD 0   ; For timing

; Mode Messages
MODE_TITLE BYTE "=== SELECT GAME MODE ===", 13, 10, 13, 10
          BYTE "1. Career Mode (Deliver 5 passengers)", 13, 10
          BYTE "2. Time Mode (60 seconds challenge)", 13, 10
          BYTE "3. Endless Mode (Play until you quit)", 13, 10, 13, 10, 0
MODE_PROMPT BYTE "Choose mode (1-3): ", 0
CAREER_MSG BYTE "Career Mode: ", 0
TIME_MSG BYTE "Time Mode: ", 0
ENDLESS_MSG BYTE "Endless Mode", 0
TIME_LEFT_MSG BYTE " Time: ", 0
TARGET_MSG BYTE " Target: ", 0
GAME_OVER_MSG BYTE "GAME OVER!", 0
LEVEL_COMPLETE_MSG BYTE "| LEVEL COMPLETE! |", 0
BORDER_LINE BYTE "+-----------------+", 0
TIME_UP_MSG BYTE "|    TIME'S UP!   |", 0

; ============ PHASE 4 VARIABLES ============
; Entity structures
NPCCar STRUCT
    posX BYTE ?
    posY BYTE ?
    direction SBYTE ?  ; 0=right, 1=down, 2=left, 3=up
    speed BYTE ?
NPCCar ENDS

Passenger STRUCT
    posX BYTE ?
    posY BYTE ?
    destX BYTE ?
    destY BYTE ?
    state BYTE ?  ; 0=waiting, 1=picked up, 2=delivered
Passenger ENDS

; Entity arrays
g_NPCCarArray NPCCar 5 DUP(<>)
g_PassengerArray Passenger 5 DUP(<>)

; Game scoring
g_Score DWORD 0
g_PassengerInTaxi BYTE 0  ; Index of passenger in taxi (255=none)
g_PassengersDelivered DWORD 0  ; Count for speed increase

; ASCII characters
BUILDING_CHAR BYTE '#'  ; Hash for buildings
ROAD_CHAR BYTE '.'      ; Dot for roads
TAXI_CHAR BYTE '@'
OBSTACLE_CHAR BYTE 'X'
BORDER_CHAR BYTE 196    ; Horizontal line ?
PASSENGER_CHAR BYTE 'P'
DESTINATION_CHAR BYTE 'D'
NPC_CAR_CHAR BYTE 'C'
BONUS_CHAR BYTE 'B'

; Color constants for board
COLOR_BUILDING = 8    ; Gray
COLOR_ROAD = 15       ; White
COLOR_TAXI = 14       ; Yellow
COLOR_OBSTACLE = 12   ; Red
COLOR_BORDER = 15     ; White
COLOR_PASSENGER = 10  ; Green
COLOR_DESTINATION = 11 ; Cyan
COLOR_NPC_CAR = 13    ; Magenta
COLOR_BONUS = 14      ; Yellow

; For connectivity check
g_Visited BYTE 400 DUP(0)

; Logo Strings
LOGO_LINE1 BYTE "  _____           _       _                      ", 13, 10, 0
LOGO_LINE2 BYTE " |  __ \         | |     | |                     ", 13, 10, 0
LOGO_LINE3 BYTE " | |__) |   _ ___| |__   | |__   ___  _   _ _ __ ", 13, 10, 0
LOGO_LINE4 BYTE " |  _  / | | / __| '_ \  | '_ \ / _ \| | | | '__|", 13, 10, 0
LOGO_LINE5 BYTE " | | \ \ |_| \__ \ | | | | | | | (_) | |_| | |   ", 13, 10, 0
LOGO_LINE6 BYTE " |_|  \_\__,_|___/_| |_| |_| |_|\___/ \__,_|_|   ", 13, 10, 0
LOGO_LINE7 BYTE "                                                 ", 13, 10, 0
LOGO_LINE8 BYTE "                                                 ", 13, 10, 0

; Game Ended ASCII Art
GAME_ENDED_LINE1 BYTE "   _____                                       _          _  ", 13, 10, 0
GAME_ENDED_LINE2 BYTE "  / ____|                                     | |        | | ", 13, 10, 0
GAME_ENDED_LINE3 BYTE " | |  __  __ _ _ __ ___   ___    ___ _ __   __| | ___  __| | ", 13, 10, 0
GAME_ENDED_LINE4 BYTE " | | |_ |/ _` | '_ ` _ \ / _ \  / _ \ '_ \ / _` |/ _ \/ _` | ", 13, 10, 0
GAME_ENDED_LINE5 BYTE " | |__| | (_| | | | | | |  __/ |  __/ | | | (_| |  __/ (_| | ", 13, 10, 0
GAME_ENDED_LINE6 BYTE "  \_____|\__,_|_| |_| |_|\___|  \___|_| |_|\__,_|\___|\__,_| ", 13, 10, 0
GAME_ENDED_LINE7 BYTE "                                                             ", 13, 10, 0
GAME_ENDED_LINE8 BYTE "                                                             ", 13, 10, 0

.code

; =============================================
; PHASE 2 PROCEDURES
; =============================================

; 2.1 Procedure: DrawCharAt
DrawCharAt PROC,
    X:DWORD, Y:DWORD, Character:BYTE, Color:DWORD
    
    ; Check bounds
    cmp X, 80
    jge exit_proc
    cmp Y, 25
    jge exit_proc
    
    ; Set color and position
    mov eax, Color
    call SetTextColor
    
    mov dh, BYTE PTR Y
    mov dl, BYTE PTR X
    call Gotoxy
    
    ; Draw character
    mov al, Character
    call WriteChar
    
exit_proc:
    ret
DrawCharAt ENDP

; Helper: Clear visited array
ClearVisited PROC
    mov ecx, 400
    mov edi, OFFSET g_Visited
    mov al, 0
    rep stosb
    ret
ClearVisited ENDP

; Helper: Count total road tiles
CountTotalRoads PROC
    mov ecx, 400
    mov esi, OFFSET g_BoardMatrix
    mov eax, 0
count_roads:
    cmp BYTE PTR [esi], 0
    jne not_road
    inc eax
not_road:
    inc esi
    loop count_roads
    ret
CountTotalRoads ENDP

; Flood-fill connectivity check from (0,0)
CheckConnectivity PROC
    LOCAL visitedCount:DWORD
    
    ; Clear visited array
    call ClearVisited
    
    ; Start flood fill from (0,0)
    mov eax, 0  ; x=0
    mov ebx, 0  ; y=0
    call FloodFill
    
    ; Count visited roads
    mov ecx, 400
    mov esi, OFFSET g_Visited
    mov eax, 0
count_visited:
    cmp BYTE PTR [esi], 1
    jne not_visited
    inc eax
not_visited:
    inc esi
    loop count_visited
    
    mov visitedCount, eax
    
    ; Count total roads
    call CountTotalRoads
    
    ; Check if most roads are reachable (allow some isolated areas)
    mov ebx, eax
    shr ebx, 2    ; 25% of total roads
    add ebx, visitedCount
    cmp ebx, eax
    jge connected
    mov eax, 0
    jmp done
connected:
    mov eax, 1
done:
    ret
CheckConnectivity ENDP

; Flood fill helper procedure
FloodFill PROC
    ; Input: eax=x, ebx=y
    ; Check bounds
    cmp eax, 20
    jge flood_exit
    cmp ebx, 20
    jge flood_exit
    cmp eax, 0
    jl flood_exit
    cmp ebx, 0
    jl flood_exit
    
    ; Calculate index: y * 20 + x
    push eax
    mov eax, ebx
    mov ecx, 20
    mul ecx
    pop ecx
    add eax, ecx
    
    ; Check if already visited
    mov esi, OFFSET g_Visited
    add esi, eax
    cmp BYTE PTR [esi], 1
    je flood_exit
    
    ; Check if it's a road
    mov edi, OFFSET g_BoardMatrix
    add edi, eax
    cmp BYTE PTR [edi], 0
    jne flood_exit
    
    ; Mark as visited
    mov BYTE PTR [esi], 1
    
    ; Recursively check 4 directions
    push eax
    push ebx
    
    ; Right
    mov eax, ecx
    inc eax
    call FloodFill
    
    ; Left  
    mov eax, ecx
    dec eax
    call FloodFill
    
    ; Down
    mov eax, ecx
    inc ebx
    call FloodFill
    
    ; Up
    mov eax, ecx
    dec ebx
    call FloodFill
    
    pop ebx
    pop eax
    
flood_exit:
    ret
FloodFill ENDP

; Check if all corners are reachable from (0,0)
CheckCornerReachability PROC
    ; Check corner (19,0) - Index 19
    mov esi, OFFSET g_Visited
    cmp BYTE PTR [esi + 19], 1
    jne corner_blocked
    
    ; Check corner (0,19) - Index 380
    cmp BYTE PTR [esi + 380], 1
    jne corner_blocked
    
    ; Check corner (19,19) - Index 399
    cmp BYTE PTR [esi + 399], 1
    jne corner_blocked
    
    mov eax, 1  ; All corners reachable
    ret
    
corner_blocked:
    mov eax, 0  ; Corner blocked
    ret
CheckCornerReachability ENDP

; Helper: Generate random 0-399
Random400 PROC
    mov eax, 400
    call RandomRange
    ret
Random400 ENDP

; 2.2 Procedure: GenerateBoard (Simplified)
GenerateBoard PROC
    LOCAL attempts:DWORD
    
    mov attempts, 0
    
generate_loop:
    inc attempts
    cmp attempts, 10  ; Limit attempts
    jg make_simple_board
    
    ; Fill with roads first
    mov ecx, 400
    mov edi, OFFSET g_BoardMatrix
    mov al, 0
    rep stosb
    
    ; Ensure starting position is clear
    mov esi, OFFSET g_BoardMatrix
    add esi, 0  ; Position (0,0) = 0*20 + 0
    mov BYTE PTR [esi], 0
    
    ; Place buildings randomly (20% = 80 tiles)
    mov ecx, 80
place_buildings:
    call Random400
    mov esi, OFFSET g_BoardMatrix
    add esi, eax
    
    ; Check safe zone (0, 1, 20, 21)
    cmp eax, 0
    je place_buildings
    cmp eax, 1
    je place_buildings
    cmp eax, 20
    je place_buildings
    cmp eax, 21
    je place_buildings
    
    cmp BYTE PTR [esi], 0  ; Only place on roads
    jne place_buildings
    mov BYTE PTR [esi], 1
    loop place_buildings
    
    ; Set taxi position (inside grid)
    mov g_TaxiPosX, 0
    mov g_TaxiPosY, 0
    
    ; Simple connectivity check
    call CheckConnectivity
    cmp eax, 1
    jne generate_loop
    
    ; Check corner reachability
    call CheckCornerReachability
    cmp eax, 1
    je connectivity_ok
    
    jmp generate_loop
    
make_simple_board:
    ; Fallback: create a simple valid board
    mov ecx, 400
    mov edi, OFFSET g_BoardMatrix
    mov al, 0
    rep stosb
    
    ; Place some buildings in a pattern
    mov ecx, 60
    mov esi, OFFSET g_BoardMatrix
simple_buildings:
    add esi, 6  ; Skip more positions
    cmp esi, OFFSET g_BoardMatrix + 400
    jge connectivity_ok
    mov BYTE PTR [esi], 1
    loop simple_buildings
    
connectivity_ok:
    ; Place obstacles
    mov ecx, 15
place_obstacles:
    call Random400
    mov esi, OFFSET g_BoardMatrix
    add esi, eax
    
    ; Check safe zone (0, 1, 20, 21)
    cmp eax, 0
    je place_obstacles
    cmp eax, 1
    je place_obstacles
    cmp eax, 20
    je place_obstacles
    cmp eax, 21
    je place_obstacles
    
    cmp BYTE PTR [esi], 0  ; Only place on roads
    jne place_obstacles
    mov BYTE PTR [esi], 2
    loop place_obstacles
    
    ; Place bonus items
    mov ecx, 5
place_bonus:
    call Random400
    mov esi, OFFSET g_BoardMatrix
    add esi, eax
    
    ; Check safe zone (0, 1, 20, 21)
    cmp eax, 0
    je place_bonus
    cmp eax, 1
    je place_bonus
    cmp eax, 20
    je place_bonus
    cmp eax, 21
    je place_bonus
    
    cmp BYTE PTR [esi], 0  ; Only place on roads
    jne place_bonus
    mov BYTE PTR [esi], 6  ; 6=bonus
    loop place_bonus
    
    ; Explicitly clear corners (Requirement 16)
    mov esi, OFFSET g_BoardMatrix
    mov BYTE PTR [esi + 0], 0    ; Top-Left
    mov BYTE PTR [esi + 19], 0   ; Top-Right
    mov BYTE PTR [esi + 380], 0  ; Bottom-Left
    mov BYTE PTR [esi + 399], 0  ; Bottom-Right
    
    ret
GenerateBoard ENDP

; 2.3 Procedure: DrawBoard
DrawBoard PROC
    LOCAL x:DWORD, y:DWORD, index:DWORD, screenX:DWORD, screenY:DWORD
    
    ; Clear screen completely
    call Clrscr
    
    ; Wait a moment to ensure clear
    mov eax, 100
    call Delay
    
    ; Draw simple game title
    mov dh, 1
    mov dl, 25
    call Gotoxy
    mov eax, COLOR_BORDER
    call SetTextColor
    mov edx, OFFSET GAME_TITLE_MSG
    call WriteString
    
    ; Draw top border
    mov screenY, 3
    mov screenX, 20
    mov x, 0
top_border:
    push COLOR_BORDER
    movzx eax, BORDER_CHAR
    push eax
    push screenY
    push screenX
    call DrawCharAt
    inc screenX
    inc x
    cmp x, 42  ; 20*2 + 2 for borders
    jl top_border
    
    ; Draw board with spacing
    mov y, 0
y_loop:
    mov screenY, 4
    mov eax, y
    add screenY, eax
    
    ; Left border
    mov screenX, 20
    push COLOR_BORDER
    movzx eax, BORDER_CHAR
    push eax
    push screenY
    push screenX
    call DrawCharAt
    
    mov x, 0
    mov screenX, 21
    x_loop:
        ; Calculate index: y * 20 + x
        mov eax, y
        mov ebx, 20
        mul ebx
        add eax, x
        mov index, eax
        
        ; Get board value
        mov esi, OFFSET g_BoardMatrix
        add esi, eax
        mov bl, [esi]
        
        ; Determine what to draw
        mov al, ROAD_CHAR
        mov ecx, COLOR_ROAD
        
        cmp bl, 1
        jne check_obstacle
        mov al, BUILDING_CHAR
        mov ecx, COLOR_BUILDING
        jmp draw_cell
        
    check_obstacle:
        cmp bl, 2
        jne check_passenger
        mov al, OBSTACLE_CHAR
        mov ecx, COLOR_OBSTACLE
        jmp draw_cell
        
    check_passenger:
        cmp bl, 3
        jne check_destination
        mov al, PASSENGER_CHAR
        mov ecx, COLOR_PASSENGER
        jmp draw_cell
        
    check_destination:
        cmp bl, 4
        jne check_npc_car
        mov al, DESTINATION_CHAR
        mov ecx, COLOR_DESTINATION
        
        ; Check if this destination belongs to the passenger in taxi
        cmp g_PassengerInTaxi, 255
        je draw_cell
        
        ; Get passenger in taxi
        push eax
        push ebx
        movzx eax, g_PassengerInTaxi
        mov ebx, SIZEOF Passenger
        mul ebx
        lea esi, g_PassengerArray
        add esi, eax
        
        ; Check if this board position (x,y) matches destination
        movzx eax, [esi].Passenger.destX
        cmp eax, x
        jne dest_no_match
        movzx eax, [esi].Passenger.destY
        cmp eax, y
        jne dest_no_match
        
        ; Match! Set color to Green
        mov ecx, COLOR_PASSENGER ; Green
        
    dest_no_match:
        pop ebx
        pop eax
        jmp draw_cell
        
    check_npc_car:
        cmp bl, 5
        jne check_bonus
        mov al, NPC_CAR_CHAR
        mov ecx, COLOR_NPC_CAR
        jmp draw_cell
        
    check_bonus:
        cmp bl, 6
        jne check_taxi
        mov al, BONUS_CHAR
        mov ecx, COLOR_BONUS
        jmp draw_cell
        
    check_taxi:
        mov eax, x
        cmp eax, g_TaxiPosX
        jne draw_cell
        mov eax, y
        cmp eax, g_TaxiPosY
        jne draw_cell
        mov al, TAXI_CHAR
        ; Set color based on taxi type
        mov eax, g_TaxiColor
        cmp eax, 1  ; Red taxi
        je red_taxi_draw
        mov ecx, COLOR_TAXI  ; Yellow (14)
        jmp draw_cell
red_taxi_draw:
        mov ecx, COLOR_OBSTACLE  ; Red (12)
        
    draw_cell:
        ; Draw the character with spacing
        push ecx
        movzx eax, al
        push eax
        push screenY
        push screenX
        call DrawCharAt
        
        ; Move to next position (2 spaces for spacing)
        add screenX, 2
        inc x
        cmp x, 20
        jl x_loop
        
    ; Right border
    push COLOR_BORDER
    movzx eax, BORDER_CHAR
    push eax
    push screenY
    push screenX
    call DrawCharAt
        
    inc y
    cmp y, 20
    jl y_loop
    
    ; Draw bottom border
    mov screenY, 24
    mov screenX, 20
    mov x, 0
bottom_border:
    push COLOR_BORDER
    movzx eax, BORDER_CHAR
    push eax
    push screenY
    push screenX
    call DrawCharAt
    inc screenX
    inc x
    cmp x, 42
    jl bottom_border
    
    ; Draw game info below board
    mov dh, 26
    mov dl, 20
    call Gotoxy
    mov eax, COLOR_BORDER
    call SetTextColor
    mov edx, OFFSET GAME_INFO_MSG
    call WriteString
    mov edx, OFFSET g_PlayerName
    call WriteString
    mov edx, OFFSET TAXI_INFO_MSG
    call WriteString
    
    ; Display taxi color
    mov eax, g_TaxiColor
    cmp eax, 1
    je show_red
    mov edx, OFFSET YELLOW_TAXI_MSG
    jmp show_color
show_red:
    mov edx, OFFSET RED_TAXI_MSG
show_color:
    call WriteString
    
    ; Display score
    mov edx, OFFSET SCORE_MSG
    call WriteString
    mov eax, g_Score
    call WriteDec
    
    ; Display Mode Info
    mov dh, 28
    mov dl, 20
    call Gotoxy
    
    mov eax, g_GameMode
    cmp eax, 1
    je show_career_info
    cmp eax, 2
    je show_time_info
    mov edx, OFFSET ENDLESS_MSG
    call WriteString
    jmp show_controls_label
    
show_career_info:
    mov edx, OFFSET CAREER_MSG
    call WriteString
    mov eax, g_PassengersDelivered
    call WriteDec
    mov edx, OFFSET TARGET_MSG
    call WriteString
    mov eax, g_TargetPassengers
    call WriteDec
    jmp show_controls_label
    
show_time_info:
    mov edx, OFFSET TIME_MSG
    call WriteString
    mov edx, OFFSET TIME_LEFT_MSG
    call WriteString
    mov eax, g_TimeRemaining
    mov ebx, 1000
    xor edx, edx
    div ebx
    call WriteDec
    mov al, 's'
    call WriteChar
    
show_controls_label:
    
    ; Show controls
    mov dh, 27
    mov dl, 15
    call Gotoxy
    mov edx, OFFSET CONTROLS_MSG
    call WriteString
    
    ; Position cursor for input
    mov dh, 29
    mov dl, 0
    call Gotoxy
    
    ret
DrawBoard ENDP

; =============================================
; PHASE 3 PROCEDURES
; =============================================

; Main game loop
GameLoop PROC
game_loop:
    ; Frame delay
    mov eax, GAME_CYCLE_DELAY
    call Delay
    
    ; Update Time Mode
    cmp g_GameMode, 2
    jne check_status
    
    ; Calculate time delta
    call GetMseconds
    mov ebx, eax        ; Save current time
    sub eax, g_LastTick ; Calculate delta
    sub g_TimeRemaining, eax
    mov g_LastTick, ebx ; Update last tick
    
    ; Check if time up
    cmp g_TimeRemaining, 0
    jle time_up_game_over
    
    ; Update display every 500ms to show time countdown
    mov eax, g_FrameCounter
    and eax, 9  ; Every ~10 frames
    cmp eax, 0
    jne check_status
    call UpdateScoreDisplay
    
check_status:
    call CheckGameStatus
    cmp eax, 1 ; Game Over / Win
    je exit_game

    ; Increment frame counter
    inc g_FrameCounter
    
    ; Always handle input (including pause key)
    call HandleInput
    
    ; Check if it's time to move taxi
    mov eax, g_FrameCounter
    mov ebx, g_TaxiSpeed
    xor edx, edx
    div ebx
    cmp edx, 0
    jne skip_taxi_movement
    
    ; Move taxi if delta is set and not paused
    cmp g_GamePaused, 0
    jne skip_taxi_movement
    cmp g_DeltaX, 0
    jne move_taxi
    cmp g_DeltaY, 0
    jne move_taxi
    jmp skip_taxi_movement
    
move_taxi:
    call MoveTaxi
    
skip_taxi_movement:
    ; Move NPC cars every few frames (independent of taxi movement)
    ; NPCs move on their own schedule - every 4 frames
    cmp g_GamePaused, 0
    jne skip_npc_movement
    
    ; Move NPC cars (Check inside procedure for individual speeds)
    call MoveNPCCars
    
skip_npc_movement:
    ; Check if exit was requested
    cmp g_GamePaused, 2
    je exit_game
skip_input:
    ; Check for ESC key in main game loop
    call ReadKey
    jz continue_loop
    cmp al, 27  ; ESC key
    je exit_game
    
continue_loop:
    jmp game_loop
    
exit_game:
    ; Show Game Ended screen
    call ShowGameEnded
    
    ; Update leaderboard with current score
    call UpdateLeaderboard
    ret
    
time_up_game_over:
    ; Draw a nice box on the side (X=64, Y=10)
    mov eax, 12 ; Red
    call SetTextColor
    
    mov dh, 9
    mov dl, 64
    call Gotoxy
    mov edx, OFFSET BORDER_LINE
    call WriteString
    
    mov dh, 10
    mov dl, 64
    call Gotoxy
    mov edx, OFFSET TIME_UP_MSG
    call WriteString
    
    mov dh, 11
    mov dl, 64
    call Gotoxy
    mov edx, OFFSET BORDER_LINE
    call WriteString
    
    mov eax, 2000
    call Delay
    jmp exit_game
GameLoop ENDP

CheckGameStatus PROC
    ; Check Career Mode Win
    cmp g_GameMode, 1
    jne check_endless
    
    mov eax, g_PassengersDelivered
    cmp eax, g_TargetPassengers
    jl status_continue
    
    ; Level Complete
    ; Level Complete
    ; Draw a nice box on the side (X=64, Y=10)
    mov eax, 10 ; Green
    call SetTextColor
    
    mov dh, 9
    mov dl, 64
    call Gotoxy
    mov edx, OFFSET BORDER_LINE
    call WriteString
    
    mov dh, 10
    mov dl, 64
    call Gotoxy
    mov edx, OFFSET LEVEL_COMPLETE_MSG
    call WriteString
    
    mov dh, 11
    mov dl, 64
    call Gotoxy
    mov edx, OFFSET BORDER_LINE
    call WriteString
    
    mov eax, 2000
    call Delay
    mov eax, 1 ; Signal exit
    ret
    
check_endless:
    ; Endless mode just continues until quit
    
status_continue:
    mov eax, 0 ; Continue
    ret
CheckGameStatus ENDP

; Handle keyboard input
HandleInput PROC
    call ReadKey
    jz no_key  ; No key pressed
    
    ; Check for extended keys (Arrow keys)
    cmp al, 0
    jne check_ascii
    
    ; Extended key - check AH
    cmp ah, 72 ; Up
    je move_up
    cmp ah, 80 ; Down
    je move_down
    cmp ah, 75 ; Left
    je move_left
    cmp ah, 77 ; Right
    je move_right
    jmp no_key

check_ascii:
    ; Convert to uppercase
    cmp al, 'a'
    jl check_keys
    cmp al, 'z'
    jg check_keys
    sub al, 32  ; Convert to uppercase
    
check_keys:
    ; Check movement keys
    cmp al, 'W'
    je move_up
    cmp al, 'S'
    je move_down
    cmp al, 'A'
    je move_left
    cmp al, 'D'
    je move_right
    cmp al, 'P'
    je toggle_pause
    cmp al, 32  ; Spacebar
    je handle_space
    cmp al, 'J'
    je save_game_key
    cmp al, 27  ; ESC key
    je exit_to_menu
    jmp no_key
    
exit_to_menu:
    ; Set a flag or jump to exit
    mov g_GamePaused, 2  ; Use 2 as exit flag
    jmp no_key
    
save_game_key:
    call SaveGame
    jmp no_key
    
handle_space:
    call CheckPickup
    call CheckDropoff
    jmp no_key
    
move_up:
    mov g_DeltaX, 0
    mov g_DeltaY, -1
    jmp no_key
    
move_down:
    mov g_DeltaX, 0
    mov g_DeltaY, 1
    jmp no_key
    
move_left:
    mov g_DeltaX, -1
    mov g_DeltaY, 0
    jmp no_key
    
move_right:
    mov g_DeltaX, 1
    mov g_DeltaY, 0
    jmp no_key
    
toggle_pause:
    ; Toggle pause state
    xor g_GamePaused, 1
    mov dh, 28
    mov dl, 25
    call Gotoxy
    cmp g_GamePaused, 1
    je show_paused
    ; Clear pause message
    mov ecx, 25
    mov al, ' '
clear_pause:
    call WriteChar
    loop clear_pause
    jmp no_key
show_paused:
    mov edx, OFFSET PAUSE_MSG
    call WriteString
    
no_key:
    ret
HandleInput ENDP

; Move taxi with collision detection
MoveTaxi PROC
    LOCAL newX:DWORD, newY:DWORD
    
    ; Calculate new position
    mov eax, g_TaxiPosX
    movsx ebx, g_DeltaX
    add eax, ebx
    mov newX, eax
    
    mov eax, g_TaxiPosY
    movsx ebx, g_DeltaY
    add eax, ebx
    mov newY, eax
    
    ; Boundary check
    cmp newX, 0
    jl boundary_hit
    cmp newX, 19
    jg boundary_hit
    cmp newY, 0
    jl boundary_hit
    cmp newY, 19
    jg boundary_hit
    
    ; Check collision
    mov eax, newX
    mov ebx, newY
    call CheckCollision
    
    ; Check collision type
    cmp al, 0
    je valid_move  ; Road
    cmp al, 2
    je hit_obstacle  ; Obstacle
    cmp al, 3
    je hit_passenger  ; Passenger
    cmp al, 5
    je hit_npc_car  ; NPC car
    cmp al, 6
    je hit_bonus  ; Bonus item
    jmp collision_hit  ; Building - can't move
    
hit_obstacle:
    ; Apply penalty based on taxi color
    mov eax, g_TaxiColor
    cmp eax, 1  ; Red taxi
    je red_obstacle
    ; Yellow taxi -4
    cmp g_Score, 4
    jl set_zero_obstacle
    sub g_Score, 4
    jmp show_obstacle_msg
red_obstacle:
    ; Red taxi -2
    cmp g_Score, 2
    jl set_zero_obstacle
    sub g_Score, 2
    jmp show_obstacle_msg
set_zero_obstacle:
    mov g_Score, 0
show_obstacle_msg:
    ; Clear message area
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov ecx, 40
    mov al, ' '
clear_msg_obs:
    call WriteChar
    loop clear_msg_obs
    ; Show message
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov edx, OFFSET OBSTACLE_HIT_MSG
    call WriteString
    call UpdateScoreDisplay
    
    ; Play Collision Sound
    mov eax, 200
    mov ebx, 200
    call PlaySound
    jmp collision_hit  ; Can't move through obstacles
    
hit_npc_car:
    ; Apply penalty based on taxi color
    mov eax, g_TaxiColor
    cmp eax, 1  ; Red taxi
    je red_car
    ; Yellow taxi -2
    cmp g_Score, 2
    jl set_zero_car
    sub g_Score, 2
    jmp show_car_msg
red_car:
    ; Red taxi -3
    cmp g_Score, 3
    jl set_zero_car
    sub g_Score, 3
    jmp show_car_msg
set_zero_car:
    mov g_Score, 0
show_car_msg:
    ; Clear message area
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov ecx, 40
    mov al, ' '
clear_msg_car:
    call WriteChar
    loop clear_msg_car
    ; Show message
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov edx, OFFSET CAR_HIT_MSG
    call WriteString
    call UpdateScoreDisplay
    
    ; Play Collision Sound
    mov eax, 200
    mov ebx, 200
    call PlaySound
    jmp collision_hit  ; Can't move through NPC cars
    
hit_passenger:
    ; -5 penalty for hitting passenger
    cmp g_Score, 5
    jl set_zero_passenger
    sub g_Score, 5
    jmp show_passenger_msg
set_zero_passenger:
    mov g_Score, 0
show_passenger_msg:
    ; Clear message area
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov ecx, 40
    mov al, ' '
clear_msg_pass:
    call WriteChar
    loop clear_msg_pass
    ; Show message
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov edx, OFFSET PASSENGER_HIT_MSG
    call WriteString
    call UpdateScoreDisplay
    
    ; Play Collision Sound
    mov eax, 200
    mov ebx, 200
    call PlaySound
    jmp collision_hit  ; Can't move through passengers
    
hit_bonus:
    ; +10 bonus points
    add g_Score, 10
    
    ; Remove bonus from board
    mov esi, OFFSET g_BoardMatrix
    mov eax, newY
    mov ebx, 20
    mul ebx
    add eax, newX
    add esi, eax
    mov BYTE PTR [esi], 0  ; Road
    
    ; Clear message area
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov ecx, 40
    mov al, ' '
clear_msg_bonus:
    call WriteChar
    loop clear_msg_bonus
    ; Show message
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov edx, OFFSET BONUS_MSG
    call WriteString
    call UpdateScoreDisplay
    
    ; Play Bonus Sound
    mov eax, 2000
    mov ebx, 100
    call PlaySound
    jmp valid_move  ; Can move through bonus
    
valid_move:
    ; Valid move - erase old taxi
    call EraseTaxi
    
    ; Update position
    mov eax, newX
    mov g_TaxiPosX, eax
    mov eax, newY
    mov g_TaxiPosY, eax
    
    ; Draw taxi at new position
    call DrawTaxi
    
    jmp reset_delta
    
boundary_hit:
    ; Clear message area
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov ecx, 40
    mov al, ' '
clear_msg_bound:
    call WriteChar
    loop clear_msg_bound
    ; Debug message for boundary
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov edx, OFFSET DEBUG_BOUNDARY_MSG
    call WriteString
    jmp reset_delta
    
collision_hit:
    ; Can't move - building hit
    
reset_delta:
    ; Reset movement deltas
    mov g_DeltaX, 0
    mov g_DeltaY, 0
    
    ret
MoveTaxi ENDP

; Check collision at X,Y coordinates
CheckCollision PROC
    ; Input: eax=X, ebx=Y
    ; Output: al=tile value
    
    ; Preserve ESI as it's used by caller (MoveNPCCars)
    push esi
    
    ; First check if position matches taxi position
    cmp eax, g_TaxiPosX
    jne not_taxi
    cmp ebx, g_TaxiPosY
    jne not_taxi
    ; Position matches taxi - return non-zero (treat as obstacle)
    mov al, 7  ; Special value for taxi collision
    pop esi
    ret
    
not_taxi:
    ; Calculate index: Y * 20 + X
    push eax
    mov eax, ebx
    mov ecx, 20
    mul ecx
    pop ecx
    add eax, ecx
    
    ; Get tile value
    mov esi, OFFSET g_BoardMatrix
    add esi, eax
    mov al, [esi]
    
    ; Restore ESI
    pop esi
    
    ret
CheckCollision ENDP

; Erase taxi from current position
EraseTaxi PROC
    LOCAL screenX:DWORD, screenY:DWORD
    
    ; Calculate screen position
    mov eax, g_TaxiPosX
    shl eax, 1  ; x * 2 for spacing
    add eax, 21  ; offset
    mov screenX, eax
    
    mov eax, g_TaxiPosY
    add eax, 4   ; offset
    mov screenY, eax
    
    ; Draw road character
    push COLOR_ROAD
    movzx eax, ROAD_CHAR
    push eax
    push screenY
    push screenX
    call DrawCharAt
    
    ret
EraseTaxi ENDP

; Draw taxi at current position
DrawTaxi PROC
    LOCAL screenX:DWORD, screenY:DWORD, taxiColor:DWORD
    
    ; Calculate screen position
    mov eax, g_TaxiPosX
    shl eax, 1  ; x * 2 for spacing
    add eax, 21  ; offset
    mov screenX, eax
    
    mov eax, g_TaxiPosY
    add eax, 4   ; offset
    mov screenY, eax
    
    ; Set color based on taxi type
    mov eax, g_TaxiColor
    cmp eax, 1  ; Red taxi
    je red_taxi_color
    mov taxiColor, COLOR_TAXI  ; Yellow (14)
    jmp draw_it
red_taxi_color:
    mov taxiColor, COLOR_OBSTACLE  ; Red (12)
draw_it:
    ; Draw taxi character
    push taxiColor
    movzx eax, TAXI_CHAR
    push eax
    push screenY
    push screenX
    call DrawCharAt
    
    ret
DrawTaxi ENDP

; Update score display without full redraw
UpdateScoreDisplay PROC
    ; Clear the entire info line first
    mov dh, 26
    mov dl, 20
    call Gotoxy
    mov ecx, 60
    mov al, ' '
clear_line:
    call WriteChar
    loop clear_line
    
    ; Redraw info
    mov dh, 26
    mov dl, 20
    call Gotoxy
    mov eax, COLOR_BORDER
    call SetTextColor
    mov edx, OFFSET GAME_INFO_MSG
    call WriteString
    mov edx, OFFSET g_PlayerName
    call WriteString
    mov edx, OFFSET TAXI_INFO_MSG
    call WriteString
    mov eax, g_TaxiColor
    cmp eax, 1
    je show_red_score
    mov edx, OFFSET YELLOW_TAXI_MSG
    jmp show_score
show_red_score:
    mov edx, OFFSET RED_TAXI_MSG
show_score:
    call WriteString
    mov edx, OFFSET SCORE_MSG
    call WriteString
    mov eax, g_Score
    call WriteDec

    ; Update Mode Info (Line 28)
    mov dh, 28
    mov dl, 20
    call Gotoxy
    
    ; Clear line first (partial)
    mov ecx, 40
    mov al, ' '
clear_mode_line:
    call WriteChar
    loop clear_mode_line
    
    mov dh, 28
    mov dl, 20
    call Gotoxy

    mov eax, g_GameMode
    cmp eax, 1
    je show_career_info_update
    cmp eax, 2
    je show_time_info_update
    mov edx, OFFSET ENDLESS_MSG
    call WriteString
    jmp exit_update_score
    
show_career_info_update:
    mov edx, OFFSET CAREER_MSG
    call WriteString
    mov eax, g_PassengersDelivered
    call WriteDec
    mov edx, OFFSET TARGET_MSG
    call WriteString
    mov eax, g_TargetPassengers
    call WriteDec
    jmp exit_update_score
    
show_time_info_update:
    mov edx, OFFSET TIME_MSG
    call WriteString
    mov edx, OFFSET TIME_LEFT_MSG
    call WriteString
    mov eax, g_TimeRemaining
    mov ebx, 1000
    xor edx, edx
    div ebx
    call WriteDec
    mov al, 's'
    call WriteChar

exit_update_score:
    ret
UpdateScoreDisplay ENDP

; Draw entity at X,Y position
DrawEntityAt PROC
    ; Input: eax=X, ebx=Y, cl=character, edx=color
    LOCAL screenX:DWORD, screenY:DWORD
    
    ; Calculate screen position
    shl eax, 1  ; x * 2 for spacing
    add eax, 21  ; offset
    mov screenX, eax
    
    add ebx, 4   ; offset
    mov screenY, ebx
    
    ; Draw character
    push edx
    movzx eax, cl
    push eax
    push screenY
    push screenX
    call DrawCharAt
    
    ret
DrawEntityAt ENDP

; =============================================
; PHASE 4 PROCEDURES
; =============================================

; Spawn all entities
SpawnEntities PROC
    call SpawnPassengers
    call SpawnNPCCars
    ret
SpawnEntities ENDP

; Initialize passengers to Delivered state (2) so they can be spawned
InitPassengers PROC
    LOCAL i:DWORD
    mov i, 0
init_loop:
    cmp i, 5
    jge done_init
    
    mov eax, i
    mov ebx, SIZEOF Passenger
    mul ebx
    lea esi, g_PassengerArray
    add esi, eax
    
    mov [esi].Passenger.state, 2 ; Set to Delivered (inactive/ready to spawn)
    
    inc i
    jmp init_loop
done_init:
    ret
InitPassengers ENDP

; Spawn passengers and destinations
SpawnPassengers PROC
    LOCAL i:DWORD, attempts:DWORD, passengerIndex:DWORD, maxPassengers:DWORD
    
    ; Random number of passengers (3-5)
    mov eax, 3
    call RandomRange
    add eax, 3  ; 3-5 range
    mov maxPassengers, eax
    
    mov i, 0
spawn_loop:
    mov eax, i
    cmp eax, maxPassengers
    jge done
    
    ; Get passenger array entry
    mov eax, i
    mov ebx, SIZEOF Passenger
    mul ebx
    lea esi, g_PassengerArray
    add esi, eax
    
    ; Skip if passenger is already active (waiting or picked up)
    cmp [esi].Passenger.state, 0
    je next_passenger ; FIX: Don't respawn waiting passengers
    cmp [esi].Passenger.state, 1
    je next_passenger
    
spawn_new:
    ; Clear old markers if they exist
    cmp [esi].Passenger.state, 2
    jne find_passenger_pos
    
    ; Remove old passenger position from board
    movzx eax, [esi].Passenger.posX
    movzx ebx, [esi].Passenger.posY
    mov ecx, 20
    push eax
    mov eax, ebx
    mul ecx
    pop ecx
    add eax, ecx
    mov edi, OFFSET g_BoardMatrix
    add edi, eax
    cmp BYTE PTR [edi], 3
    jne check_old_dest
    mov BYTE PTR [edi], 0
    
check_old_dest:
    ; Remove old destination from board
    movzx eax, [esi].Passenger.destX
    movzx ebx, [esi].Passenger.destY
    mov ecx, 20
    push eax
    mov eax, ebx
    mul ecx
    pop ecx
    add eax, ecx
    mov edi, OFFSET g_BoardMatrix
    add edi, eax
    cmp BYTE PTR [edi], 4
    jne find_passenger_pos
    mov BYTE PTR [edi], 0
    
    ; Spawn passenger position
find_passenger_pos:
    mov attempts, 0
find_pass_loop:
    inc attempts
    cmp attempts, 50
    jg skip_passenger
    
    call Random400
    mov ebx, eax
    
    ; Check safe zone (0, 1, 20, 21)
    cmp ebx, 0
    je find_pass_loop
    cmp ebx, 1
    je find_pass_loop
    cmp ebx, 20
    je find_pass_loop
    cmp ebx, 21
    je find_pass_loop
    
    ; Check if position is valid (road, not occupied)
    mov edi, OFFSET g_BoardMatrix
    add edi, ebx
    cmp BYTE PTR [edi], 0
    jne find_pass_loop
    
    ; Convert index to X,Y
    mov eax, ebx
    mov ecx, 20
    xor edx, edx
    div ecx
    ; eax=Y, edx=X
    
    ; Check collision with Taxi (Requirement 9)
    cmp dl, BYTE PTR g_TaxiPosX
    jne check_y
    cmp al, BYTE PTR g_TaxiPosY
    je find_pass_loop
    
check_y:
    mov [esi].Passenger.posX, dl
    mov [esi].Passenger.posY, al
    mov passengerIndex, ebx
    
    ; Place passenger on board
    mov edi, OFFSET g_BoardMatrix
    add edi, ebx
    mov BYTE PTR [edi], 3  ; 3=passenger
    
    ; Draw passenger on screen
    movzx eax, [esi].Passenger.posX
    movzx ebx, [esi].Passenger.posY
    mov cl, PASSENGER_CHAR
    mov edx, COLOR_PASSENGER
    call DrawEntityAt
    
    ; Spawn destination position
    mov attempts, 0
find_dest_pos:
    inc attempts
    cmp attempts, 50
    jg skip_passenger
    
    call Random400
    mov ebx, eax
    
    ; Check safe zone (0, 1, 20, 21)
    cmp ebx, 0
    je find_dest_pos
    cmp ebx, 1
    je find_dest_pos
    cmp ebx, 20
    je find_dest_pos
    cmp ebx, 21
    je find_dest_pos
    
    ; Check if position is valid and different from passenger
    mov edi, OFFSET g_BoardMatrix
    add edi, ebx
    cmp BYTE PTR [edi], 0
    jne find_dest_pos
    
    ; Check not same position as passenger
    cmp ebx, passengerIndex
    je find_dest_pos
    
    ; Convert index to X,Y
    mov eax, ebx
    mov ecx, 20
    xor edx, edx
    div ecx
    
    ; Check not same as passenger
    cmp dl, [esi].Passenger.posX
    jne dest_ok
    cmp al, [esi].Passenger.posY
    je find_dest_pos
    
dest_ok:
    mov [esi].Passenger.destX, dl
    mov [esi].Passenger.destY, al
    mov [esi].Passenger.state, 0  ; waiting
    
    ; Place destination on board
    mov edi, OFFSET g_BoardMatrix
    add edi, ebx
    mov BYTE PTR [edi], 4  ; 4=destination
    
    ; Draw destination on screen
    movzx eax, [esi].Passenger.destX
    movzx ebx, [esi].Passenger.destY
    mov cl, DESTINATION_CHAR
    mov edx, COLOR_DESTINATION
    call DrawEntityAt
    
next_passenger:
    inc i
    jmp spawn_loop
    
skip_passenger:
    inc i
    jmp spawn_loop
    
done:
    ret
SpawnPassengers ENDP

; Spawn NPC cars
SpawnNPCCars PROC
    LOCAL i:DWORD, attempts:DWORD
    
    mov i, 0
spawn_loop:
    cmp i, 5
    jge done
    
    ; Get NPC car array entry
    mov eax, i
    mov ebx, SIZEOF NPCCar
    mul ebx
    lea esi, g_NPCCarArray
    add esi, eax
    
    ; Find valid position for all cars
    mov attempts, 0
find_pos:
    inc attempts
    cmp attempts, 50
    jg skip_car
    
    call Random400
    mov ebx, eax
    
    ; Check safe zone (0, 1, 20, 21)
    cmp ebx, 0
    je find_pos
    cmp ebx, 1
    je find_pos
    cmp ebx, 20
    je find_pos
    cmp ebx, 21
    je find_pos
    
    ; Check if position is valid (road)
    mov edi, OFFSET g_BoardMatrix
    add edi, ebx
    cmp BYTE PTR [edi], 0
    jne find_pos
    
    ; Convert index to X,Y
    mov eax, ebx
    mov ecx, 20
    xor edx, edx
    div ecx
    
    mov [esi].NPCCar.posX, dl
    mov [esi].NPCCar.posY, al
    
set_direction:
    
    ; Random direction (0-3)
    mov eax, 4
    call RandomRange
    mov [esi].NPCCar.direction, al
    ; Set NPC speed based on difficulty
    mov eax, 6
    sub eax, g_Difficulty  ; Easy=5, Medium=4, Hard=3
    mov [esi].NPCCar.speed, al
    
    ; Place car on board
    mov edi, OFFSET g_BoardMatrix
    add edi, ebx
    mov BYTE PTR [edi], 5  ; 5=NPC car
    
    ; Draw car on screen
    movzx eax, [esi].NPCCar.posX
    movzx ebx, [esi].NPCCar.posY
    mov cl, NPC_CAR_CHAR
    mov edx, COLOR_NPC_CAR
    call DrawEntityAt
    
    inc i
    jmp spawn_loop
    
skip_car:
    inc i
    jmp spawn_loop
    
done:
    ; DEBUG: Spawn indicator
    push 15
    mov eax, 'S'
    push eax
    push 6 ; Y
    push 70 ; X
    call DrawCharAt
    
    ret
SpawnNPCCars ENDP

; Check for passenger pickup
CheckPickup PROC
    LOCAL i:DWORD, passengerX:BYTE, passengerY:BYTE
    
    ; Check if already carrying passenger
    cmp g_PassengerInTaxi, 255
    jne already_carrying
    
    mov i, 0
check_loop:
    cmp i, 5
    jge not_found
    
    ; Get passenger entry
    mov eax, i
    mov ebx, SIZEOF Passenger
    mul ebx
    lea esi, g_PassengerArray
    add esi, eax
    
    ; Check if passenger is waiting
    cmp [esi].Passenger.state, 0
    jne next_passenger
    
    ; Check adjacency (4 directions) and ON position
    movzx eax, [esi].Passenger.posX
    movzx ebx, [esi].Passenger.posY
    mov passengerX, al
    mov passengerY, bl
    
    ; If we reach here, taxi is within 1 tile of passenger
    ; But we must ensure it's not diagonal if we only want 4-connectivity + ON
    ; The current logic allows diagonals (dx <= 1 && dy <= 1)
    ; If we want strict 4-way + ON:
    ; (dx=0 && dy=0) OR (dx=0 && |dy|=1) OR (|dx|=1 && dy=0)
    
    mov eax, g_TaxiPosX
    movzx ebx, passengerX
    sub eax, ebx
    ; eax = dx
    
    mov ecx, g_TaxiPosY
    movzx ebx, passengerY
    sub ecx, ebx
    ; ecx = dy
    
    ; Check ON (0,0)
    cmp eax, 0
    jne check_adj
    cmp ecx, 0
    je pickup_found
    
check_adj:
    ; Check if diagonal (both non-zero)
    cmp eax, 0
    je check_dy
    cmp ecx, 0
    jne next_passenger ; Diagonal
    
    ; dx != 0, dy must be 0 (checked above)
    ; check |dx| == 1
    cmp eax, 1
    je pickup_found
    cmp eax, -1
    je pickup_found
    jmp next_passenger
    
check_dy:
    ; dx == 0, check |dy| == 1
    cmp ecx, 1
    je pickup_found
    cmp ecx, -1
    je pickup_found
    jmp next_passenger
    
next_passenger:
    inc i
    jmp check_loop
    
pickup_found:
    ; Update passenger state
    mov [esi].Passenger.state, 1
    mov eax, i
    mov g_PassengerInTaxi, al
    
    ; Remove passenger from board matrix
    movzx eax, passengerX
    movzx ebx, passengerY
    mov ecx, 20
    push eax
    mov eax, ebx
    mul ecx
    pop ecx
    add eax, ecx
    mov edi, OFFSET g_BoardMatrix
    add edi, eax
    mov BYTE PTR [edi], 0  ; Road
    
    ; Draw road at passenger position
    movzx eax, passengerX
    movzx ebx, passengerY
    mov cl, ROAD_CHAR
    mov edx, COLOR_ROAD
    call DrawEntityAt
    
    ; Update score
    ; add g_Score, 10 ; REMOVED per Requirement 11 (Total +10 only on dropoff)
    
    ; Clear message area
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov ecx, 40
    mov al, ' '
clear_msg_pickup:
    call WriteChar
    loop clear_msg_pickup
    
    ; Show message and update score display
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov edx, OFFSET PICKUP_MSG
    call WriteString
    
    ; Update score display
    ; Update score display
    call UpdateScoreDisplay
    
    ; Play Pickup Sound
    mov eax, 1000
    mov ebx, 100
    call PlaySound
    
already_carrying:
not_found:
    ret
CheckPickup ENDP

; Check for passenger dropoff
CheckDropoff PROC
    LOCAL destX:BYTE, destY:BYTE
    
    ; Check if carrying passenger
    cmp g_PassengerInTaxi, 255
    je not_carrying
    
    ; Get passenger entry
    movzx eax, g_PassengerInTaxi
    mov ebx, SIZEOF Passenger
    mul ebx
    lea esi, g_PassengerArray
    add esi, eax
    
    ; Check if passenger is picked up
    cmp [esi].Passenger.state, 1
    jne not_carrying
    
    ; Check adjacency to destination (4 directions)
    movzx eax, [esi].Passenger.destX
    movzx ebx, [esi].Passenger.destY
    mov destX, al
    mov destY, bl
    
    ; Check if taxi is ON or adjacent to ANY destination D
    ; First check current position
    mov eax, g_TaxiPosX
    mov ebx, g_TaxiPosY
    call CheckCollision
    cmp al, 4  ; Check if current position has destination marker
    je dropoff_found
    
    ; Check adjacent positions (4 directions)
    ; Check right
    mov eax, g_TaxiPosX
    inc eax
    cmp eax, 20
    jge check_left
    mov ebx, g_TaxiPosY
    call CheckCollision
    cmp al, 4
    je dropoff_found
    
check_left:
    mov eax, g_TaxiPosX
    dec eax
    cmp eax, 0
    jl check_down
    mov ebx, g_TaxiPosY
    call CheckCollision
    cmp al, 4
    je dropoff_found
    
check_down:
    mov eax, g_TaxiPosX
    mov ebx, g_TaxiPosY
    inc ebx
    cmp ebx, 20
    jge check_up
    call CheckCollision
    cmp al, 4
    je dropoff_found
    
check_up:
    mov eax, g_TaxiPosX
    mov ebx, g_TaxiPosY
    dec ebx
    cmp ebx, 0
    jl not_at_dest
    call CheckCollision
    cmp al, 4
    jne not_at_dest
    
dropoff_found:
    
    ; Successful dropoff
    mov [esi].Passenger.state, 2
    mov g_PassengerInTaxi, 255
    
    ; Remove destination from board matrix
    movzx eax, destX
    movzx ebx, destY
    mov ecx, 20
    push eax
    mov eax, ebx
    mul ecx
    pop ecx
    add eax, ecx
    mov edi, OFFSET g_BoardMatrix
    add edi, eax
    mov BYTE PTR [edi], 0  ; Road
    
    ; Draw road at destination position
    movzx eax, destX
    movzx ebx, destY
    mov cl, ROAD_CHAR
    mov edx, COLOR_ROAD
    call DrawEntityAt
    
    ; Update score
    add g_Score, 10
    inc g_PassengersDelivered
    
    ; Check if need to increase NPC speed (every 2 deliveries)
    mov eax, g_PassengersDelivered
    and eax, 1  ; Check if even
    cmp eax, 0
    jne skip_speed_increase
    call IncreaseNPCSpeed
    
skip_speed_increase:
    ; Clear message area
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov ecx, 40
    mov al, ' '
clear_msg_dropoff:
    call WriteChar
    loop clear_msg_dropoff
    
    ; Show message
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov edx, OFFSET DROPOFF_MSG
    call WriteString
    
    ; Update score display
    ; Update score display
    call UpdateScoreDisplay
    
    ; Play Dropoff Sound
    mov eax, 1500
    mov ebx, 150
    call PlaySound
    
    ; Spawn new passenger
    call SpawnPassengers
    
not_at_dest:
    jmp not_carrying ; No space to drop (or not at destination)

not_carrying:
    ret
CheckDropoff ENDP

; Increase NPC car speed
IncreaseNPCSpeed PROC
    LOCAL i:DWORD
    
    mov i, 0
speed_loop:
    cmp i, 5
    jge done
    
    ; Get NPC car entry
    mov eax, i
    mov ebx, SIZEOF NPCCar
    mul ebx
    lea esi, g_NPCCarArray
    add esi, eax
    
    ; Decrease speed value (lower = faster)
    cmp [esi].NPCCar.speed, 2
    jle skip_increase  ; Don't go below 2
    dec [esi].NPCCar.speed
    
skip_increase:
    inc i
    jmp speed_loop
    
done:
    ret
IncreaseNPCSpeed ENDP

; Move all NPC cars
MoveNPCCars PROC
    LOCAL i:DWORD, newX:DWORD, newY:DWORD, oldX:DWORD, oldY:DWORD
    
    mov i, 0
    
move_loop:
    cmp i, 5
    jge done
    
    ; Get NPC car entry
    mov eax, i
    mov ebx, SIZEOF NPCCar
    mul ebx
    lea esi, g_NPCCarArray
    add esi, eax
    
    ; Skip cars with invalid positions
    cmp [esi].NPCCar.posX, 255
    je next_car
    
    ; Check if it's time to move this car based on its speed
    mov eax, g_FrameCounter
    xor edx, edx
    movzx ebx, [esi].NPCCar.speed
    div ebx
    cmp edx, 0
    jne next_car ; Not time to move yet
    
    ; Get current position
    movzx eax, [esi].NPCCar.posX
    mov oldX, eax
    movzx eax, [esi].NPCCar.posY
    mov oldY, eax
    
    ; Calculate new position based on direction
    mov eax, oldX
    mov newX, eax
    mov eax, oldY
    mov newY, eax
    
    movsx eax, [esi].NPCCar.direction
    cmp eax, 0  ; right
    jne check_dir1
    inc newX
    jmp check_collision
    
check_dir1:
    cmp eax, 1  ; down
    jne check_dir2
    inc newY
    jmp check_collision
    
check_dir2:
    cmp eax, 2  ; left
    jne check_dir3
    dec newX
    jmp check_collision
    
check_dir3:  ; up
    dec newY
    
check_collision:
    ; Check boundaries
    cmp newX, 0
    jl try_turn_right
    cmp newX, 19
    jg try_turn_right
    cmp newY, 0
    jl try_turn_right
    cmp newY, 19
    jg try_turn_right
    
    ; Check collision with building or other entities
    mov eax, newX
    mov ebx, newY
    call CheckCollision
    
    ; NPC cars can only move on roads (value 0)
    ; Avoid: buildings(1), obstacles(2), passengers(3), destinations(4), other NPCs(5), bonus(6), taxi(7)
    cmp al, 0  ; Road
    je do_move
    
    ; If not road, try turning right first (more natural behavior)
    
try_turn_right:
    ; Try turning right (current + 1) mod 4
    movsx eax, [esi].NPCCar.direction
    inc eax
    and eax, 3  ; mod 4
    mov [esi].NPCCar.direction, al
    
    ; Recalculate position
    mov eax, oldX
    mov newX, eax
    mov eax, oldY
    mov newY, eax
    
    movsx eax, [esi].NPCCar.direction
    cmp eax, 0
    jne turn_right_dir1
    inc newX
    jmp check_turn_right
turn_right_dir1:
    cmp eax, 1
    jne turn_right_dir2
    inc newY
    jmp check_turn_right
turn_right_dir2:
    cmp eax, 2
    jne turn_right_dir3
    dec newX
    jmp check_turn_right
turn_right_dir3:
    dec newY
    
check_turn_right:
    ; Check if right turn is valid
    cmp newX, 0
    jl try_turn_left
    cmp newX, 19
    jg try_turn_left
    cmp newY, 0
    jl try_turn_left
    cmp newY, 19
    jg try_turn_left
    
    mov eax, newX
    mov ebx, newY
    call CheckCollision
    cmp al, 0
    je do_move
    
try_turn_left:
    ; Try turning left (current + 3) mod 4 = current - 1
    movsx eax, [esi].NPCCar.direction
    add eax, 2  ; +2 from right turn = +3 total from original
    and eax, 3
    mov [esi].NPCCar.direction, al
    
    ; Recalculate position
    mov eax, oldX
    mov newX, eax
    mov eax, oldY
    mov newY, eax
    
    movsx eax, [esi].NPCCar.direction
    cmp eax, 0
    jne turn_left_dir1
    inc newX
    jmp check_turn_left
turn_left_dir1:
    cmp eax, 1
    jne turn_left_dir2
    inc newY
    jmp check_turn_left
turn_left_dir2:
    cmp eax, 2
    jne turn_left_dir3
    dec newX
    jmp check_turn_left
turn_left_dir3:
    dec newY
    
check_turn_left:
    ; Check if left turn is valid  
    cmp newX, 0
    jl reverse_dir
    cmp newX, 19
    jg reverse_dir
    cmp newY, 0
    jl reverse_dir
    cmp newY, 19
    jg reverse_dir
    
    mov eax, newX
    mov ebx, newY
    call CheckCollision
    cmp al, 0
    je do_move
    
reverse_dir:
    ; Last resort: Reverse direction (turn 180 degrees)
    movsx eax, [esi].NPCCar.direction
    add eax, 2
    cmp eax, 4
    jl no_wrap
    sub eax, 4
no_wrap:
    mov [esi].NPCCar.direction, al
    
    ; Recalculate new position with reversed direction
    mov eax, oldX
    mov newX, eax
    mov eax, oldY
    mov newY, eax
    
    movsx eax, [esi].NPCCar.direction
    cmp eax, 0
    jne rev_dir1
    inc newX
    jmp check_reversed
    
rev_dir1:
    cmp eax, 1
    jne rev_dir2
    inc newY
    jmp check_reversed
    
rev_dir2:
    cmp eax, 2
    jne rev_dir3
    dec newX
    jmp check_reversed
    
rev_dir3:
    dec newY
    
check_reversed:
    ; Check collision again after reversing
    ; Check boundaries
    cmp newX, 0
    jl stay_put
    cmp newX, 19
    jg stay_put
    cmp newY, 0
    jl stay_put
    cmp newY, 19
    jg stay_put
    
    ; Check collision
    mov eax, newX
    mov ebx, newY
    call CheckCollision
    cmp al, 0  ; Road
    je do_move  ; Reversed direction is clear, move there
    
stay_put:
    ; Don't move this frame - all directions blocked
    jmp next_car
    
do_move:
    ; Erase old position on board matrix
    mov eax, oldX
    mov ebx, oldY
    mov ecx, 20
    push eax
    mov eax, ebx
    mul ecx
    pop ecx
    add eax, ecx
    mov edi, OFFSET g_BoardMatrix
    add edi, eax
    mov BYTE PTR [edi], 0  ; Road
    
    ; Draw road at old position
    mov eax, oldX
    mov ebx, oldY
    mov cl, ROAD_CHAR
    mov edx, COLOR_ROAD
    call DrawEntityAt
    
    ; Update position - CRITICAL FIX: Use correct values for X and Y
    mov eax, newX
    mov [esi].NPCCar.posX, al
    mov eax, newY
    mov [esi].NPCCar.posY, al
    
    ; Place at new position on board matrix
    mov eax, newX
    mov ebx, newY
    mov ecx, 20
    push eax
    mov eax, ebx
    mul ecx
    pop ecx
    add eax, ecx
    mov edi, OFFSET g_BoardMatrix
    add edi, eax
    mov BYTE PTR [edi], 5  ; NPC car
    
    ; Draw car at new position
    mov eax, newX
    mov ebx, newY
    mov cl, NPC_CAR_CHAR
    mov edx, COLOR_NPC_CAR
    call DrawEntityAt
    
    ; Force cursor reset to avoid flickering cursor on car
    mov dh, 29
    mov dl, 0
    call Gotoxy
    
next_car:
    inc i
    jmp move_loop
    
done:
    ret
MoveNPCCars ENDP

; =============================================
; PHASE 1 PROCEDURES
; =============================================

DefaultLeaderboardInit PROC
    mov ecx, 10
    mov esi, OFFSET g_Leaderboard
init_loop:
    ; Set default name "AAA"
    mov BYTE PTR [esi], 'A'
    mov BYTE PTR [esi + 1], 'A'
    mov BYTE PTR [esi + 2], 'A'
    mov BYTE PTR [esi + 3], 0
    ; Set score to 0
    mov DWORD PTR [esi + 32], 0
    ; Set date to empty
    mov BYTE PTR [esi + 36], 0
    add esi, SIZEOF LeaderboardEntry
    loop init_loop
    ret
DefaultLeaderboardInit ENDP

ReadLeaderboard PROC
    ; Always initialize with default values first
    call DefaultLeaderboardInit
    
    mov edx, OFFSET HIGHSCORES_FILE
    call OpenInputFile
    mov g_FileHandle, eax
    
    cmp eax, INVALID_HANDLE_VALUE
    jne read_file
    ; File doesn't exist, create it with defaults
    call WriteLeaderboard
    jmp exit_proc

read_file:
    mov edx, OFFSET g_Leaderboard
    mov ecx, SIZEOF LeaderboardEntry * 10
    call ReadFromFile
    
    mov eax, g_FileHandle
    call CloseFile
exit_proc:
    ret
ReadLeaderboard ENDP

WriteLeaderboard PROC
    mov edx, OFFSET HIGHSCORES_FILE
    call CreateOutputFile
    mov g_FileHandle, eax
    
    cmp eax, INVALID_HANDLE_VALUE
    jne write_file
    jmp exit_proc

write_file:
    mov edx, OFFSET g_Leaderboard
    mov ecx, SIZEOF LeaderboardEntry * 10
    call WriteToFile
    
    mov eax, g_FileHandle
    call CloseFile
exit_proc:
    ret
WriteLeaderboard ENDP

ShowMainMenu PROC
menu_loop:
    call Clrscr
    mov edx, OFFSET MENU_TITLE
    call WriteString
    mov edx, OFFSET PROMPT_MSG
    call WriteString
    
    call ReadInt
    mov g_MenuChoice, eax
    
    cmp eax, 1
    jl invalid
    cmp eax, 6
    jg invalid
    
    ; Play Click Sound
    mov eax, 1000
    mov ebx, 50
    call PlaySound
    
    jmp valid
    
invalid:
    mov edx, OFFSET INVALID_CHOICE_MSG
    call WriteString
    call Crlf
    mov eax, 1000
    call Delay
    jmp menu_loop
    
valid:
    ret
ShowMainMenu ENDP

ShowGameModeMenu PROC
    call Clrscr
    mov edx, OFFSET MODE_TITLE
    call WriteString
    
mode_loop:
    mov edx, OFFSET MODE_PROMPT
    call WriteString
    call ReadInt
    
    cmp eax, 1
    jl invalid_mode
    cmp eax, 3
    jg invalid_mode
    
    mov g_GameMode, eax ; FIX: Save mode BEFORE clobbering EAX for sound
    
    ; Play Click Sound
    push eax ; Save mode
    mov eax, 1000
    mov ebx, 50
    call PlaySound
    pop eax ; Restore mode
    
    ; Initialize mode specific variables
    cmp eax, 2
    je init_time_mode
    cmp eax, 1
    je init_career_mode
    jmp mode_done
    
init_time_mode:
    mov g_TimeRemaining, 60000 ; 60 seconds in ms
    call GetMseconds
    mov g_LastTick, eax
    jmp mode_done
    
init_career_mode:
    mov g_TargetPassengers, 5
    jmp mode_done
    
invalid_mode:
    mov edx, OFFSET INVALID_CHOICE_MSG
    call WriteString
    call Crlf
    jmp mode_loop
    
mode_done:
    ret
ShowGameModeMenu ENDP

; Show leaderboard
ShowLeaderboard PROC
    call Clrscr
    mov edx, OFFSET LEADERBOARD_TITLE
    call WriteString
    
    mov ecx, 10
    mov esi, OFFSET g_Leaderboard
    mov ebx, 1
    
display_loop:
    ; Show rank number
    mov eax, ebx
    call WriteDec
    mov edx, OFFSET RANK_MSG
    call WriteString
    
    ; Check if entry is empty
    cmp BYTE PTR [esi], 0
    je empty_entry
    
    ; Show name
    mov edx, esi
    call WriteString
    mov edx, OFFSET SCORE_SEPARATOR
    call WriteString
    
    ; Show score
    mov eax, DWORD PTR [esi + 32]
    call WriteDec
    jmp next_entry
    
empty_entry:
    mov edx, OFFSET EMPTY_SLOT_MSG
    call WriteString
    
next_entry:
    call Crlf
    add esi, SIZEOF LeaderboardEntry
    inc ebx
    loop display_loop
    
    call Crlf
    mov edx, OFFSET CONTINUE_MSG
    call WriteString
    call ReadChar
    ret
ShowLeaderboard ENDP

; Show instructions
ShowInstructions PROC
    call Clrscr
    mov edx, OFFSET INSTRUCTIONS_TITLE
    call WriteString
    mov edx, OFFSET INSTRUCTIONS_TEXT
    call WriteString
    mov edx, OFFSET CONTINUE_MSG
    call WriteString
    call ReadChar
    ret
ShowInstructions ENDP

; Get player name and taxi color
GetNameAndColor PROC
    ; Get taxi color FIRST (Requirement 5)
color_loop:
    mov edx, OFFSET COLOR_PROMPT
    call WriteString
    call ReadInt
    
    cmp eax, 1
    jl invalid_color
    cmp eax, 3
    jg invalid_color
    
    ; Check if Random (3)
    cmp eax, 3
    jne set_color
    
    ; Randomly pick 1 or 2
    mov eax, 2
    call RandomRange ; Returns 0 or 1
    add eax, 1       ; Returns 1 or 2
    
set_color:
    mov g_TaxiColor, eax
    
    ; Set taxi speed based on color and difficulty
    cmp eax, 1  ; Red taxi
    je set_red_speed
    ; Yellow taxi base speed
    mov eax, g_Difficulty
    add eax, 1  ; 2-4 range
    mov g_TaxiSpeed, eax
    jmp color_valid
set_red_speed:
    ; Red taxi base speed (slower)
    mov eax, g_Difficulty
    add eax, 2  ; 3-5 range
    mov g_TaxiSpeed, eax
    
color_valid:
    ; Play Click Sound
    mov eax, 1000
    mov ebx, 50
    call PlaySound

    ; Get player name SECOND
    mov edx, OFFSET NAME_PROMPT
    call WriteString
    mov edx, OFFSET g_PlayerName
    mov ecx, 31
    call ReadString
    
    ; Play Click Sound
    mov eax, 1000
    mov ebx, 50
    call PlaySound
    
    ret
    
invalid_color:
    mov edx, OFFSET INVALID_COLOR_MSG
    call WriteString
    call Crlf
    jmp color_loop
    
GetNameAndColor ENDP

; Save game state
SaveGame PROC
    mov edx, OFFSET SAVEGAME_FILE
    call CreateOutputFile
    mov g_FileHandle, eax
    
    cmp eax, INVALID_HANDLE_VALUE
    jne save_data
    ; Clear message area first
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov ecx, 40
    mov al, ' '
clear_save_msg:
    call WriteChar
    loop clear_save_msg
    ; Show save failed message
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov edx, OFFSET SAVE_FAILED_MSG
    call WriteString
    jmp exit_save
    
save_data:
    ; Save game state
    mov edx, OFFSET g_BoardMatrix
    mov ecx, 400
    call WriteToFile
    
    mov edx, OFFSET g_TaxiPosX
    mov ecx, 8  ; 2 DWORDs
    call WriteToFile
    
    mov edx, OFFSET g_Score
    mov ecx, 4
    call WriteToFile
    
    mov edx, OFFSET g_PassengerArray
    mov ecx, SIZEOF Passenger * 5
    call WriteToFile
    
    mov edx, OFFSET g_NPCCarArray
    mov ecx, SIZEOF NPCCar * 5
    call WriteToFile
    
    ; Save additional state (Requirement 17)
    mov edx, OFFSET g_GameMode
    mov ecx, 4
    call WriteToFile
    
    mov edx, OFFSET g_TimeRemaining
    mov ecx, 4
    call WriteToFile
    
    mov edx, OFFSET g_TargetPassengers
    mov ecx, 4
    call WriteToFile
    
    mov edx, OFFSET g_PassengersDelivered
    mov ecx, 4
    call WriteToFile
    
    mov edx, OFFSET g_Difficulty
    mov ecx, 4
    call WriteToFile
    
    mov edx, OFFSET g_TaxiColor
    mov ecx, 4
    call WriteToFile
    
    mov edx, OFFSET g_TaxiSpeed
    mov ecx, 4
    call WriteToFile
    
    mov edx, OFFSET g_PlayerName
    mov ecx, 32
    call WriteToFile
    
    ; Clear message area first
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov ecx, 40
    mov al, ' '
clear_save_success:
    call WriteChar
    loop clear_save_success
    ; Show save success message
    mov dh, 2
    mov dl, 20
    call Gotoxy
    mov edx, OFFSET SAVE_SUCCESS_MSG
    call WriteString
    
    mov eax, g_FileHandle
    call CloseFile
    
exit_save:
    mov eax, 1000
    call Delay
    ret
SaveGame ENDP

; Load game state
LoadGame PROC
    mov edx, OFFSET SAVEGAME_FILE
    call OpenInputFile
    mov g_FileHandle, eax
    
    cmp eax, INVALID_HANDLE_VALUE
    jne load_data
    call Clrscr
    mov edx, OFFSET LOAD_FAILED_MSG
    call WriteString
    call Crlf
    call WaitMsg
    jmp exit_load
    
load_data:
    ; Load game state
    mov edx, OFFSET g_BoardMatrix
    mov ecx, 400
    call ReadFromFile
    
    mov edx, OFFSET g_TaxiPosX
    mov ecx, 8
    call ReadFromFile
    
    mov edx, OFFSET g_Score
    mov ecx, 4
    call ReadFromFile
    
    mov edx, OFFSET g_PassengerArray
    mov ecx, SIZEOF Passenger * 5
    call ReadFromFile
    
    mov edx, OFFSET g_NPCCarArray
    mov ecx, SIZEOF NPCCar * 5
    call ReadFromFile
    
    ; Load additional state (Requirement 17)
    mov edx, OFFSET g_GameMode
    mov ecx, 4
    call ReadFromFile
    
    mov edx, OFFSET g_TimeRemaining
    mov ecx, 4
    call ReadFromFile
    
    mov edx, OFFSET g_TargetPassengers
    mov ecx, 4
    call ReadFromFile
    
    mov edx, OFFSET g_PassengersDelivered
    mov ecx, 4
    call ReadFromFile
    
    mov edx, OFFSET g_Difficulty
    mov ecx, 4
    call ReadFromFile
    
    mov edx, OFFSET g_TaxiColor
    mov ecx, 4
    call ReadFromFile
    
    mov edx, OFFSET g_TaxiSpeed
    mov ecx, 4
    call ReadFromFile
    
    mov edx, OFFSET g_PlayerName
    mov ecx, 32
    call ReadFromFile
    
    call Clrscr
    mov edx, OFFSET LOAD_SUCCESS_MSG
    call WriteString
    call Crlf
    call WaitMsg
    
    mov eax, g_FileHandle
    call CloseFile
    mov eax, 1
    jmp exit_load_success
    
exit_load:
    mov eax, 0
exit_load_success:
    ret
LoadGame ENDP

; Show difficulty selection
ShowDifficulty PROC
    call Clrscr
    mov edx, OFFSET DIFFICULTY_TITLE
    call WriteString
    
    ; Show current difficulty
    mov eax, g_Difficulty
    cmp eax, 1
    je show_easy
    cmp eax, 2
    je show_medium
    mov edx, OFFSET HARD_MSG
    jmp show_current
show_easy:
    mov edx, OFFSET EASY_MSG
    jmp show_current
show_medium:
    mov edx, OFFSET MEDIUM_MSG
show_current:
    call WriteString
    call Crlf
    call Crlf
    
diff_loop:
    mov edx, OFFSET DIFFICULTY_PROMPT
    call WriteString
    call ReadInt
    
    cmp eax, 1
    jl invalid_diff
    cmp eax, 3
    jg invalid_diff
    
    mov g_Difficulty, eax
    
    ; Play Click Sound
    mov eax, 1000
    mov ebx, 50
    call PlaySound
    
    ret
    
invalid_diff:
    mov edx, OFFSET INVALID_CHOICE_MSG
    call WriteString
    call Crlf
    jmp diff_loop
ShowDifficulty ENDP

; Update leaderboard with current score
UpdateLeaderboard PROC
    LOCAL i:DWORD, insertPos:DWORD
    
    ; Find insertion position
    mov insertPos, 10  ; Default to end (no insertion)
    mov i, 0
    mov esi, OFFSET g_Leaderboard
    
find_pos:
    cmp i, 10
    jge insert_score
    
    ; Compare current score with leaderboard entry
    mov eax, g_Score
    cmp eax, DWORD PTR [esi + 32]  ; Compare with score field
    jg found_position
    
    add esi, SIZEOF LeaderboardEntry
    inc i
    jmp find_pos
    
found_position:
    mov eax, i
    mov insertPos, eax
    
insert_score:
    ; If insertPos is 10, score doesn't qualify
    cmp insertPos, 10
    jge no_update
    
    ; Shift entries down
    mov ecx, 9
    sub ecx, insertPos  ; Number of entries to shift
    cmp ecx, 0
    jle insert_entry
    
    ; Calculate source and destination for shifting
    mov eax, 9
    mov ebx, SIZEOF LeaderboardEntry
    mul ebx
    lea esi, g_Leaderboard
    add esi, eax  ; Point to last entry
    
shift_loop:
    ; Copy entry from previous position
    push ecx
    push esi
    
    ; Source: current position - SIZEOF LeaderboardEntry
    mov edi, esi
    sub edi, SIZEOF LeaderboardEntry
    
    ; Copy entire entry
    mov ecx, SIZEOF LeaderboardEntry
    rep movsb
    
    pop esi
    pop ecx
    
    sub esi, SIZEOF LeaderboardEntry
    loop shift_loop
    
insert_entry:
    ; Insert new entry at insertPos
    mov eax, insertPos
    mov ebx, SIZEOF LeaderboardEntry
    mul ebx
    lea esi, g_Leaderboard
    add esi, eax
    
    ; Copy player name
    mov edi, esi
    mov esi, OFFSET g_PlayerName
    mov ecx, 32
    rep movsb
    
    ; Set score
    mov eax, g_Score
    mov DWORD PTR [edi], eax  ; edi points to score field after name copy
    
    ; Clear date field (simple)
    add edi, 4
    mov ecx, 8
    mov al, 0
    rep stosb
    
    ; Save updated leaderboard
    call WriteLeaderboard
    
no_update:
    ret
UpdateLeaderboard ENDP

; Create default save file if none exists
CreateDefaultSave PROC
    ; Check if save file exists
    mov edx, OFFSET SAVEGAME_FILE
    call OpenInputFile
    cmp eax, INVALID_HANDLE_VALUE
    je create_default
    ; File exists, close and return
    call CloseFile
    ret
    
create_default:
    ; Initialize default game state
    call GenerateBoard
    mov g_TaxiPosX, 0
    mov g_TaxiPosY, 0
    mov g_Score, 0
    mov g_PassengerInTaxi, 255
    mov g_Score, 0
    mov g_PassengerInTaxi, 255
    mov g_PassengersDelivered, 0
    call InitPassengers ; FIX: Initialize passengers before spawning
    call SpawnEntities
    
    ; Save this as default
    call SaveGame
    ret
CreateDefaultSave ENDP

; Play Sound (Frequency in EAX, Duration in EBX)
PlaySound PROC
    ; Save registers
    push eax
    push ebx
    
    ; Irvine32 Beep: EAX=Frequency, EBX=Duration
    ; But Irvine32 Beep might be different or not exist. 
    ; Actually Irvine32 has a Beep procedure? No, it's usually Windows API.
    ; Irvine32 usually wraps WriteWindowsMsg or similar.
    ; Let's try calling Windows API Beep directly if Irvine32 doesn't have it.
    ; But wait, Irvine32 usually includes Windows.inc which has Beep.
    ; Let's assume standard Irvine32 usage.
    ; Actually, let's just use a simple implementation if possible.
    ; Irvine32 library usually has a Beep procedure? No.
    ; Let's use the standard Windows API Beep.
    ; INVOKE Beep, frequency, duration
    ; But we are in MASM with Irvine32.
    ; Let's just use the registers as arguments if we can't invoke.
    ; Wait, Irvine32 doesn't expose Beep directly.
    ; I'll use `mov eax, freq`, `mov ebx, duration`, `call Beep`? No.
    ; I'll try to use `call Beep` assuming it's available or linked.
    ; If not, I might need to define it.
    ; Irvine32.inc includes SmallWin.inc which might have it.
    ; Let's try `INVOKE Beep, eax, ebx`.
    ; But I need to make sure `Beep` is prototyped.
    ; Irvine32 usually prototypes it.
    
    INVOKE Beep, eax, ebx
    
    pop ebx
    pop eax
    ret
PlaySound ENDP

; Show Logo Procedure
ShowLogo PROC
    call Clrscr
    mov eax, 14 ; Yellow
    call SetTextColor
    
    mov edx, OFFSET LOGO_LINE1
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET LOGO_LINE2
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET LOGO_LINE3
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET LOGO_LINE4
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET LOGO_LINE5
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET LOGO_LINE6
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET LOGO_LINE7
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET LOGO_LINE8
    call WriteString
    mov eax, 1000
    call Delay
    
    ret
ShowLogo ENDP

; Show Game Ended Screen
ShowGameEnded PROC
    call Clrscr
    
    ; Play Game Over Sound
    mov eax, 500
    mov ebx, 300
    call PlaySound
    mov eax, 400
    mov ebx, 300
    call PlaySound
    mov eax, 300
    mov ebx, 500
    call PlaySound

    mov eax, 12  ; Red
    call SetTextColor
    
    mov edx, OFFSET GAME_ENDED_LINE1
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET GAME_ENDED_LINE2
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET GAME_ENDED_LINE3
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET GAME_ENDED_LINE4
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET GAME_ENDED_LINE5
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET GAME_ENDED_LINE6
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET GAME_ENDED_LINE7
    call WriteString
    mov eax, 200
    call Delay
    
    mov edx, OFFSET GAME_ENDED_LINE8
    call WriteString
    mov eax, 1500
    call Delay
    
    ret
ShowGameEnded ENDP

; =============================================
; MAIN PROCEDURE
; =============================================
main PROC
    ; Initialize random seed
    call Randomize
    
    ; Show Intro Logo
    call ShowLogo
    
    ; Read existing leaderboard
    call ReadLeaderboard
    
    ; Create default save file if it doesn't exist
    call CreateDefaultSave
    
main_loop:
    ; Show main menu and get choice
    call ShowMainMenu
    
    ; Process menu choice
    mov eax, g_MenuChoice
    cmp eax, 1
    je start_game
    cmp eax, 2
    je continue_game
    cmp eax, 3
    je change_difficulty
    cmp eax, 4
    je view_leaderboard
    cmp eax, 5
    je read_instructions
    cmp eax, 6
    je exit_program
    
start_game:
    call GetNameAndColor
    
    ; Set taxi speed based on color
    ; Yellow taxi is faster (lower = faster)
    mov eax, g_TaxiColor
    cmp eax, 1  ; Red taxi
    je set_red_speed
    ; Yellow taxi - faster
    mov g_TaxiSpeed, 2
    jmp continue_game_setup
set_red_speed:
    ; Red taxi - slower
    mov g_TaxiSpeed, 4
    
continue_game_setup:
    call ShowGameModeMenu
    call GenerateBoard
    
    ; Reset game state
    mov g_FrameCounter, 0
    mov g_GamePaused, 0
    mov g_DeltaX, 0
    mov g_DeltaY, 0
    mov g_Score, 0
    mov g_PassengerInTaxi, 255  ; No passenger
    mov g_PassengersDelivered, 0
    
    ; Spawn entities
    call InitPassengers ; FIX: Initialize passengers before spawning
    call SpawnEntities
    
    call DrawBoard
    
    ; Ensure taxi is visible
    call DrawTaxi
    
    ; Start game loop
    call GameLoop
    
    jmp main_loop
    
continue_game:
    call LoadGame
    cmp eax, 1
    jne main_loop
    ; If load successful, reset game state and start
    mov g_FrameCounter, 0
    mov g_GamePaused, 0
    mov g_DeltaX, 0
    mov g_DeltaY, 0
    mov g_PassengerInTaxi, 255  ; No passenger initially
    
    call DrawBoard
    call GameLoop
    jmp main_loop
    
change_difficulty:
    call ShowDifficulty
    jmp main_loop
    
view_leaderboard:
    call ShowLeaderboard
    jmp main_loop
    
read_instructions:
    call ShowInstructions
    jmp main_loop
    
exit_program:
    ; Save leaderboard before exit
    call WriteLeaderboard
    
    exit
main ENDP
END main