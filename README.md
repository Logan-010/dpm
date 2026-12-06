# DPM (Distributed Package Manager)

DPM is a package manager designed to be decentralized (federated). There are no
'central repositories', only your own sources that you can configure.

Packages & their dependencies are cryptographically verified to be correct.

<!--toc:start-->
- [DPM (Distributed Package Manager)](#dpm-distributed-package-manager)
  - [TO-DO](#to-do)
    - [Client](#client)
    - [Source](#source)
    - [Lib](#lib)
    - [Spec](#spec)
<!--toc:end-->

## TO-DO

### Client

End-client for fetching and installing packages.

- [ ] Configuration handling (parsing, storage, etc.)
- [ ] Package fetching
- [ ] Package search
- [ ] Package installation

### Source

Server for hosting packages.

- [ ] Configuration handling (sub-sources, storage, etc.)
- [ ] HTTP API

### Lib

Shared library and primitives.

- [x] DPM manifest parser
- [x] DPM package parser
- [x] DPM verifier
- [x] Cryptography primitives
- [ ] Sources
  - [x] API
  - [ ] Fetching
  - [ ] Searching

### Spec

A loose, simple, and permissive format for packages. Easy to parse, read, and write.

- [x] DPM manifest spec
- [x] DPM package spec
