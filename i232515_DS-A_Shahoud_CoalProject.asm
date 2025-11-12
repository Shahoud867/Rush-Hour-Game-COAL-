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
