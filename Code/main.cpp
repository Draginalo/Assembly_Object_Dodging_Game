#include <windows.h>
#include <random>
#include <iostream>

using namespace std;

extern "C" void runGame();

//High level struct to work with asm entity struct
struct entity {
    COORD position;
    char charVal;
};

//High level clear screen function
extern "C" void clearScreen(HANDLE consoleHandle, LPDWORD charsWritten) {
	PCWSTR sequence = L"\x1b[2J";
	DWORD dfg = wcslen(sequence);
	WriteConsoleW(consoleHandle, sequence, (DWORD)wcslen(sequence), charsWritten, 0);
	SetConsoleCursorPosition(consoleHandle, { 0, 0 });
}

//High level function to fill console spaces with a character (This is done in high level because I could not figure out how get 
// the low level windows api function call to work
extern "C" void fillCharacters(HANDLE consoleHandle, CHAR charToFill, DWORD numberToFill, COORD startLocation, DWORD charsWritten) {
	FillConsoleOutputCharacterA(consoleHandle, charToFill, numberToFill, startLocation, &charsWritten);
}

//High level function to fill console spaces with multiple characters (This is done in high level because I could not figure out how get 
// the low level windows api function call to work
extern "C" void writeCharacters(HANDLE consoleHandle, LPCSTR chars, DWORD charsLength, COORD location, DWORD charsWritten) {
	WriteConsoleOutputCharacterA(consoleHandle, chars, charsLength, location, &charsWritten);
}

//High level input handler function
extern "C" void handleInput(HANDLE consoleHandle, entity *player) {
    DWORD recordsRead = 0;
    INPUT_RECORD inputBuffer[128];
    GetNumberOfConsoleInputEvents(consoleHandle, &recordsRead); //This is to fix a bug/feature that makes everything only move when inputs happen for some reason
    if (recordsRead > 0) 
    {
        ReadConsoleInputA(consoleHandle, inputBuffer, 128, &recordsRead); //Reads input events
        int d = 0;
        char t;
        for (int i = 0; i < recordsRead; i++)
        {
            switch (inputBuffer[i].EventType)
            {
            case KEY_EVENT: // keyboard input
                if (inputBuffer[i].Event.KeyEvent.bKeyDown) {
                    if (inputBuffer[i].Event.KeyEvent.wVirtualKeyCode == 83) //S key
                    {
                        player->position.Y += 1;
                    }
                    else if (inputBuffer[i].Event.KeyEvent.wVirtualKeyCode == 65) //A key
                    {
                        player->position.X -= 1;
                    }
                    else if (inputBuffer[i].Event.KeyEvent.wVirtualKeyCode == 68) //D key
                    {
                        player->position.X += 1;
                    }
                    else if (inputBuffer[i].Event.KeyEvent.wVirtualKeyCode == 87) //D key
                    {
                        player->position.Y -= 1;
                    }
                }
                break;

            case MOUSE_EVENT: // mouse input
                break;

            case WINDOW_BUFFER_SIZE_EVENT: // scrn buf. resizing
                break;

            case FOCUS_EVENT:  // disregard focus events

            case MENU_EVENT:   // disregard menu events
                break;

            default:
                break;
            }
        }
    }
}

//High level function to get a random number for enemies
random_device rd;
mt19937 gen(rd());
extern "C" int getRandomNumber(int min, int max) {
    uniform_int_distribution<> distrib(min, max);

    int randomValue = distrib(gen);

    return randomValue;
}

int main() {
	runGame(); //Actually runs the game
	return 0;
}