# hello OS x86_64

**hello OS x86_64** is a lightweight, 64-bit operating system kernel designed for the x86_64 architecture, written in C and Assembly. Operating in x86_64 long mode, it demonstrates core OS development concepts by initializing essential system components and outputting text to the VGA text buffer. This project serves as an educational resource for developers exploring low-level programming and x86_64 OS design.

## Preview


<div align="center">
  <img src="assets/Screenshot1.png" alt="Screenshot1"/>

  <img src="assets/Screenshot2.png" alt="Screenshot2"/>

</div>

## Features

- **x86_64 Long Mode**: Fully compliant with the x86_64 architecture, operating in 64-bit long mode.
- **Minimal Bootloader**: Written in Assembly, leveraging GRUB to boot the kernel.
- **VGA Text Output**: Simple text printing to the VGA text buffer for console output.
- **Cross-Compilation**: Built using an x86_64-elf toolchain for portability.
- **Modular Design**: Separates kernel logic and display functionality for clarity and extensibility.

## x86_64 Architecture Support

Hello OS adheres to the x86_64 architecture by performing the following steps during initialization:

- **Global Descriptor Table (GDT)**: Sets up a minimal GDT and loads it to define segment descriptors for 64-bit mode.
- **Page Tables**: Configures page tables, including:
  - PML4 (Page Map Level 4)
  - PDP (Page Directory Pointer)
  - PD (Page Directory) with two 2MiB pages
- **Physical Address Extension (PAE)**: Enables PAE to support 64-bit addressing.
- **Long Mode Enable (EFER.LME)**: Sets the Long Mode Enable bit in the EFER register.
- **CR3 and Paging**: Loads the CR3 register with the PML4 address and enables paging.
- **Far Jump to Long Mode**: Performs a far jump to the 64-bit entry point to switch to long mode.
- **Kernel Entry**: Calls the external `kernel_main` function to start the 64-bit kernel.

## Project Structure

```
.
├── grub.cfg      # GRUB configuration for booting the OS
├── linker.ld     # Linker script defining the kernel's memory layout
├── Makefile      # Automates compilation, linking, and ISO creation
└── src
    ├── boot.asm  # Bootloader code to initialize the system and transition to long mode
    ├── kernel.c  # Core kernel logic, including `kernel_main` entry point
    ├── print.c   # VGA text buffer printing functions
    └── print.h   # Header file for print function declarations
```

## Prerequisites

To build and run Hello OS, ensure the following tools are installed:

- **NASM**: Assembler for compiling `boot.asm`.
- **x86_64-elf-gcc**: Cross-compiler for C code targeting x86_64.
- **x86_64-elf-ld**: Cross-linker for linking object files.
- **GRUB 2**: Bootloader for creating a bootable ISO.
- **QEMU**: Emulator for testing the OS.
- **Make**: For build automation.

Install dependencies on Arch Linux with:

```bash
sudo pacman -S nasm binutils grub make wget xorriso qemu-system-x86
```

### Manual Cross-Compiler Setup (x86_64-elf-gcc and x86_64-elf-ld)

To build the required `x86_64-elf-gcc` and `x86_64-elf-ld` toolchain from source on Arch Linux:

1. **Install Build Dependencies**:

   ```bash
   sudo pacman -S base-devel gmp mpc mpfr texinfo bison flex gawk
   ```
   
2. **Setup Cross-Compiler (x86_64-elf-gcc and x86_64-elf-ld)**

```bash
# Create a directory for the toolchain
mkdir ~/cross-compiler 
cd ~/cross-compiler

# Set environment variables 
export PREFIX="$HOME/cross-compiler" 
export TARGET=x86_64-elf 
export PATH="$PREFIX/bin:$PATH"

# Download and build binutils 
wget https://ftp.gnu.org/gnu/binutils/binutils-2.41.tar.xz
tar -xf binutils-2.41.tar.xz 
mkdir build-binutils 
cd build-binutils
../binutils-2.41/configure --target=$TARGET --prefix="$PREFIX" --with-sysroot --disable-nls --disable-werror
make 
make install

# Download and build GCC 
cd .. 
wget https://ftp.gnu.org/gnu/gcc/gcc-13.2.0/gcc-13.2.0.tar.xz
tar -xf gcc-13.2.0.tar.xz 
mkdir build-gcc 
cd build-gcc
../gcc-13.2.0/configure --target=$TARGET --prefix="$PREFIX" --disable-nls --enable-languages=c,c++ --without-headers
make all-gcc 
make all-target-libgcc 
make install-gcc 
make install-target-libgcc
```

## Building the OS

1. Clone the repository:

   ```bash
   git clone https://github.com/Wnanovex/hello-OS-x86_64.git
   cd hello-OS-x86_64
   ```

2. Build the OS:

   ```bash
   make
   ```

   This generates a bootable ISO file (`hello-os.iso`) in the project root.

## Running the OS

Test Hello OS using QEMU:

```bash
make run
```

This boots the ISO in QEMU, displaying a message via the VGA text buffer after transitioning to 64-bit long mode.

## Cleaning Up

Remove generated files:

```bash
make clean
```

## Acknowledgments

- Inspired by the OSDev Wiki and the open-source OS development community.
- Built with tools from the GNU Project, GRUB, and QEMU.