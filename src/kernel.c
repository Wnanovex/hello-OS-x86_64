#include "print.h"


void kernel_main(void) {
    terminal_initialize();

    terminal_setcolor(vga_entry_color(VGA_COLOR_LIGHT_BLUE, VGA_COLOR_BLACK));
    terminal_writestring("/*  _   _      _ _          ___  ____   */\n");
    terminal_writestring("/* | | | | ___| | | ___    / _ \\/ ___|  */\n");
    terminal_writestring("/* | |_| |/ _ \\ | |/ _ \\  | | | \\___ \\  */\n");
    terminal_writestring("/* |  _  |  __/ | | (_) | | |_| |___) | */\n");
    terminal_writestring("/* |_| |_|\\___|_|_|\\___/   \\___/|____/  */\n\n\n");
    
    terminal_setcolor(vga_entry_color(VGA_COLOR_LIGHT_GREEN, VGA_COLOR_BLACK));
    terminal_writestring("Hello, x86_64 Kernel World!\n");
    
    terminal_setcolor(vga_entry_color(VGA_COLOR_YELLOW, VGA_COLOR_BLACK));
    terminal_writestring("64-bit kernel is running successfully!\n");
    
    terminal_setcolor(vga_entry_color(VGA_COLOR_LIGHT_CYAN, VGA_COLOR_BLACK));
    terminal_writestring("Welcome to Hello OS!\n");
    
    terminal_setcolor(vga_entry_color(VGA_COLOR_WHITE, VGA_COLOR_BLACK));
    terminal_writestring("System initialized and ready.\n");

    terminal_setcolor(vga_entry_color(VGA_COLOR_CYAN, VGA_COLOR_BLACK));
    terminal_writestring("-)(^_^)(-");
    
    // Infinite loop
    while (1) {
        __asm__ volatile ("hlt");
    }
}