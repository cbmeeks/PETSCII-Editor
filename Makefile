# PETSCII Editor - build with KickAssembler, run in VICE
KICKASS ?= /data/gdrive/bin/kickass/current/KickAss.jar
X64     ?= x64sc
C1541   ?= c1541
PRG     := build/petscii.prg
D64     := build/petscii.d64
SRC     := $(wildcard src/*.asm)

all: $(PRG)

$(PRG): $(SRC)
	@mkdir -p build
	java -jar $(KICKASS) src/main.asm -o $(PRG) -vicesymbols -showmem -symbolfiledir build

# Disk image: one PRG named "PETSCII EDITOR"
$(D64): $(PRG)
	$(C1541) -format "petscii editor,pe" d64 $(D64) -write $(PRG) "petscii editor"

d64: $(D64)

# Run the PRG directly (injected into RAM)
run: $(PRG)
	$(X64) -autostart $(PRG) -moncommands build/main.vs

# Build the D64 and boot it in VICE (LOAD"*",8,1 + RUN, warp while loading)
rund64: $(D64)
	$(X64) -autostart-warp -drive8truedrive -moncommands build/main.vs -autostart $(D64)

# Scripted tests: build variants, run them in VICE, check the disks
test:
	tests/run_tests.sh

clean:
	rm -rf build

.PHONY: all d64 run rund64 test clean
