.PHONY: verify package-test app-test build

verify:
	Scripts/verify.sh verify

package-test:
	Scripts/verify.sh package-test

app-test:
	Scripts/verify.sh app-test

build:
	Scripts/verify.sh build
