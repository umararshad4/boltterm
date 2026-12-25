export BLOOD_TOOLCHAIN := 0.0.23
BLOOD ?= blood
.PHONY: all check test
all:
	@mkdir -p build
	$(BLOOD) build --release --opt 3 -o build/boltterm
check:
	$(BLOOD) check
	$(BLOOD) lint
test:
	$(BLOOD) test --release
