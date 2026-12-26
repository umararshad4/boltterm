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
.PHONY: desktop package
desktop: all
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
