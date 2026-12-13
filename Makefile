.PHONY: setup build flash flash-batch web ipo services clean

setup:
	./scripts/setup.sh

build:
	./scripts/build.sh

flash:
	./scripts/flash.sh $(ARGS)

flash-batch:
	./scripts/flash-batch.sh $(ARGS)

web:
	./scripts/web.sh

ipo:
	sudo ./scripts/serve-ipo.sh

services:
	./scripts/install-launchd.sh

clean:
	rm -rf vial-qmk/.build vial-qmk/*.uf2 vial-qmk/*.hex firmware/*.uf2
