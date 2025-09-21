ASM = nasm
CC = x86_64-elf-gcc
LD = x86_64-elf-ld

# Compiler flags for kernel
CFLAGS = -ffreestanding -O2 -Wall -Wextra -nostdlib -lgcc \
         -mcmodel=kernel -mno-red-zone -mno-mmx -mno-sse -mno-sse2

ASMFLAGS = -f elf64

# Source files
ASM_SOURCES = src/boot.asm
C_SOURCES = src/kernel.c src/print.c

# Object files
ASM_OBJECTS = $(ASM_SOURCES:.asm=.o)
C_OBJECTS = $(C_SOURCES:.c=.o)
OBJECTS = $(ASM_OBJECTS) $(C_OBJECTS)

# Targets
TARGET = kernel.elf
ISO_TARGET = dist/hello-os.iso

.PHONY: all clean iso run debug check-multiboot

all: iso

$(TARGET): $(OBJECTS) linker.ld
	$(LD) -n -o $@ -T linker.ld $(OBJECTS)

%.o: %.asm
	$(ASM) $(ASMFLAGS) $< -o $@

%.o: %.c
	$(CC) -c $< -o $@ $(CFLAGS)

iso: $(TARGET)
	mkdir -p isodir/boot/grub
	mkdir -p dist
	cp $(TARGET) isodir/boot/kernel.elf
	cp grub.cfg isodir/boot/grub/
	grub-mkrescue -o $(ISO_TARGET) isodir

run: 
	qemu-system-x86_64 -cdrom $(ISO_TARGET)

debug: iso
	qemu-system-x86_64 -cdrom $(ISO_TARGET) -s -S

clean:
	rm -f $(OBJECTS) $(TARGET) $(ISO_TARGET)
	rm -rf isodir dist

check-multiboot: $(TARGET)
	grub-file --is-x86-multiboot2 $(TARGET) && echo "Multiboot2 confirmed" || echo "Not multiboot2"
