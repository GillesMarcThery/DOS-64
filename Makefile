ASM=nasm
CC=gcc
LD=ld

CFLAGS=-ffreestanding -m32 -O2 -Wall -Wextra -fno-pic -fno-stack-protector -no-pie
LDFLAGS=-m elf_i386 -T linker.ld

all: iso

build/start.o: boot/start.asm
	mkdir -p build
	$(ASM) -f elf32 boot/start.asm -o build/start.o

build/kernel.o: kernel/kernel.c
	mkdir -p build
	$(CC) $(CFLAGS) -c kernel/kernel.c -o build/kernel.o

build/kernel.elf: build/start.o build/kernel.o
	$(LD) $(LDFLAGS) build/start.o build/kernel.o -o build/kernel.elf

iso: build/kernel.elf
	mkdir -p iso/boot
	cp build/kernel.elf iso/boot/kernel.elf
	grub-mkrescue -o build/DOS-64.iso iso

run: iso
	qemu-system-x86_64 -cdrom build/DOS-64.iso

clean:
	rm -rf build
	rm -f iso/boot/kernel.elf