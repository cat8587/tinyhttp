LINKER := ld
ASSEMBLER := nasm

DEBUG_LINK_FLAGS :=
DEBUG_ASM_FLAGS := -felf64 -g
RELEASE_LINK_FLAGS := -s
RELEASE_ASM_FLAGS := -felf64

CONFIG_FILES := $(wildcard config/*)
INCLUDE_FILES := $(wildcard include/*.inc)
SOURCES := $(wildcard src/*.asm)
DEBUG_OBJECT_PATHS := $(patsubst src/%.asm,build/debug/objects/%.o,$(SOURCES))
RELEASE_OBJECT_PATHS := $(patsubst src/%.asm,build/release/objects/%.o,$(SOURCES))

-include config/Makefile.inc

build: build/debug/tinyhttp

test: build/debug/tinyhttp
	$<

strace: build/debug/tinyhttp | private
	strace -f -o private/strace_log $<

clean_debug:
	rm -r build/debug

build/debug:
	mkdir -p $@
	mkdir -p $@/objects

build/debug/tinyhttp: $(DEBUG_OBJECT_PATHS) | build/debug
	$(LINKER) $(DEBUG_LINK_FLAGS) -o $@ $^

build/debug/objects/%.o: src/%.asm $(INCLUDE_FILES) $(CONFIG_FILES) | build/debug
	$(ASSEMBLER) $(DEBUG_ASM_FLAGS) -o $@ $<


build_release: build/release/tinyhttp

test_release: build/release/tinyhttp
	$<

strace_release: build/release/tinyhttp | private
	strace -f -o private/strace_log $<

clean_release:
	rm -r build/release

build/release:
	mkdir -p $@
	mkdir -p $@/objects

build/release/tinyhttp: $(RELEASE_OBJECT_PATHS) | build/release
	$(LINKER) $(RELEASE_LINK_FLAGS) -o $@ $^

build/release/objects/%.o: src/%.asm $(INCLUDE_FILES) $(CONFIG_FILES) | build/release
	$(ASSEMBLER) $(RELEASE_ASM_FLAGS) -o $@ $<

private:
	mkdir -p $@

clean: clean_debug clean_release

default_config: default-config/
	cp -r $< config/

.PHONY: build test strace clean_debug build_release test_release strace_release clean_release clean default_config
