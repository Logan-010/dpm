.DEFAULT_GOAL := build

CABAL  ?= cabal
STRIP  ?= strip
ORMOLU ?= ormolu
HLINT  ?= hlint

TARGET  := exe:dpm
RELEASE := --project-file=cabal.project.release

SRC_DIRS := source client lib test
HS_FILES := $(shell find $(SRC_DIRS) -type f -name '*.hs')

.PHONY: all build build-dev run run-dev test \
        fmt fmt-check lint check clean

all: build

# Build

build:
	$(CABAL) build $(TARGET) $(RELEASE)
	$(STRIP) --strip-all "$$($(CABAL) list-bin $(TARGET) $(RELEASE))"

build-dev:
	$(CABAL) build all

# Run

run: build
	"$$($(CABAL) list-bin $(TARGET) $(RELEASE))" $(ARGS)

run-dev:
	$(CABAL) run $(TARGET) -- $(ARGS)

# Test

test:
	$(CABAL) test all --test-show-details=direct

# Code quality

fmt:
	$(ORMOLU) --mode inplace $(HS_FILES)
	cabal-fmt -i dpm.cabal

fmt-check:
	$(ORMOLU) --mode check $(HS_FILES)
	cabal-fmt --check dpm.cabal

lint:
	$(HLINT) $(SRC_DIRS)

check: fmt-check lint test

# Cleanup

clean:
	$(CABAL) clean
