.PHONY: build
build: 
	cabal build exe:dpm --project-file=cabal.project.release
	strip --strip-all $$(cabal list-bin exe:dpm --project-file=cabal.project.release)

.PHONY: build-dev
build-dev: 
	cabal build exe:dpm

.PHONY: run
run: build
	cabal run exe:dpm --project-file=cabal.project.release

.PHONY: run-dev
run-dev: build-dev
	cabal run exe:dpm

.PHONY: test
test:
	cabal test --test-show-details=direct

.PHONY: fmt
fmt:
	ormolu app/**/*.hs -i
	ormolu lib/**/*.hs -i
	ormolu test/*.hs -i
	cabal-fmt *.cabal -i

.PHONY: lint
lint:
	hlint app/**/*.hs
	hlint lib/**/*.hs
