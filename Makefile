SHELL := /bin/sh
KONTUR_SRC ?= ../kontur-lang/lang/kontur.c
KONTUR ?= .build/kontur
APP := .build/relay
SDL_CFLAGS := $(shell pkg-config --cflags sdl2)
SDL_LIBDIR := $(shell pkg-config --variable=libdir sdl2)
ENGINE_FLAGS = --c-libdir "$(CURDIR)/.build" --c-lib relay_sdl --c-libdir "$(SDL_LIBDIR)" --c-lib SDL2
.PHONY: all run check test debug clean smoke
all: $(APP) assets/relay.wad
.build:
	mkdir -p .build
.build/lang/kontur: $(KONTUR_SRC) | .build
	mkdir -p .build/lang
	cp "$<" .build/lang/kontur.c
	clang -O2 -pthread .build/lang/kontur.c -lm -o $@
.build/kontur: .build/lang/kontur
	$< self build --cc clang --check -o $@
.build/librelay_sdl.a: native/sdl.c | .build
	@pkg-config --exists sdl2 || { echo "SDL2 development files required"; exit 1; }
	clang -std=c11 -O2 -Wall -Wextra -Werror $(SDL_CFLAGS) -c $< -o .build/sdl.o
	ar rcs $@ .build/sdl.o
.build/map: $(wildcard tools/map/*.k) $(KONTUR) | .build
	$(KONTUR) build tools/map --cc clang -o $@
assets/relay.wad: .build/map assets/base.lmp
	.build/map
$(APP): $(wildcard src/*.k) .build/librelay_sdl.a $(KONTUR)
	$(KONTUR) build src release --cc clang $(ENGINE_FLAGS) -o $@
check: $(KONTUR)
	$(KONTUR) check tools/map
	$(KONTUR) check src
debug: $(KONTUR) assets/relay.wad
	clang -c tests/null.c -o .build/null.o
	ar rcs .build/libnull.a .build/null.o
	$(KONTUR) build src debug --cc clang --asan --c-libdir "$(CURDIR)/.build" --c-lib null -o .build/debug
	.build/debug --test
	python3 tests/wad.py .build/debug
run: all
	$(APP) $(ARGS)
test: all
	$(APP) --test
	python3 tests/wad.py $(APP)
smoke: all
	SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy $(APP) --smoke
clean:
	rm -rf .build

.PHONY: app
app: all
	./tools/mac-app.sh

.PHONY: package
package: app
	./tools/package.sh
