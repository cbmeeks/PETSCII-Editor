# PETSCII Editor - build with KickAssembler, run in VICE
KICKASS ?= /data/gdrive/bin/kickass/current/KickAss.jar
X64     ?= x64sc
PRG     := build/petscii.prg
SRC     := $(wildcard src/*.asm)

all: $(PRG)

$(PRG): $(SRC)
	@mkdir -p build
	java -jar $(KICKASS) src/main.asm -o $(PRG) -vicesymbols -showmem -symbolfiledir build

run: $(PRG)
	$(X64) -autostart $(PRG) -moncommands build/main.vs

clean:
	rm -rf build

.PHONY: all run clean
