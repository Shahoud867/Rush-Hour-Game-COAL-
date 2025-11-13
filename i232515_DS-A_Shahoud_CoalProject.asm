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

