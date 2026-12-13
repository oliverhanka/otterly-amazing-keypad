.PHONY: setup build flash web ipo services clean

setup:
	./scripts/setup.sh

build:
	./scripts/build.sh

flash:
	./scripts/flash.sh

web:
	./scripts/web.sh

ipo:
	sudo ./scripts/serve-ipo.sh

services:
	./scripts/install-launchd.sh

clean:
	rm -rf vial-qmk/.build vial-qmk/*.uf2 vial-qmk/*.hex firmware/*.uf2
