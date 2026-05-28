#include <stdint.h>
#include <stddef.h>

#define VGA_MEMORY ((volatile uint16_t*)0xB8000)
#define VGA_WIDTH 80
#define VGA_HEIGHT 25

static uint8_t color = 0x0F;
static size_t row = 0;
static size_t col = 0;

static void putchar(char c) {
    if (c == '\n') {
        col = 0;
        row++;
        return;
    }

    VGA_MEMORY[row * VGA_WIDTH + col] = ((uint16_t)color << 8) | c;
    col++;

    if (col >= VGA_WIDTH) {
        col = 0;
        row++;
    }
}

static void print(const char* s) {
    while (*s) {
        putchar(*s++);
    }
}

void kernel_main(void) {
    for (size_t i = 0; i < VGA_WIDTH * VGA_HEIGHT; i++) {
        VGA_MEMORY[i] = ((uint16_t)color << 8) | ' ';
    }

    print("DOS-64 v0.1\n");
    print("Kernel 64 bits charge avec succes.\n\n");
    print("C:\\>");
    
    while (1) {
        __asm__ volatile ("hlt");
    }
}
