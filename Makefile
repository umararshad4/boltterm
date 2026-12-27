export BLOOD_TOOLCHAIN := 0.0.23
BLOOD ?= blood
.PHONY: all release baseline check test jump navigation
all: release
release: jump
	/bin/zsh -f release.zsh "$(BLOOD)"
baseline: jump
	$(BLOOD) build --release --opt 3 -o build/boltterm-baseline
jump:
	@mkdir -p build
	cd jump && $(BLOOD) build --release --opt 3 -o ../build/bolt-jump
navigation: jump
	/bin/zsh -f tests/navigation.zsh
check:
	cd jump && $(BLOOD) check && $(BLOOD) lint
	$(BLOOD) check
	$(BLOOD) lint
test: navigation
	cd jump && $(BLOOD) test --release
	$(BLOOD) test --release
.PHONY: desktop package
desktop: all
	/bin/zsh -f tests/fast-startup.zsh
	build/boltterm --render-test
	/bin/zsh -f tests/desktop.zsh
package: all
	/bin/zsh -f package.zsh
.PHONY: install
install: package
	/bin/zsh -f install.zsh

.PHONY: report
report:
	@mkdir -p build
	cd bench/report && $(BLOOD) test --release && $(BLOOD) build --release -o ../../build/report
	build/report bench/desktop-a.csv bench/desktop-b.csv
