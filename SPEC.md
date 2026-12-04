# DPM Package Spec

`dpm` files are a simple format for the DPM package manager.

## Rules

- A DPM package has the extension `.dpm`.
- The contents of a `.dpm` file is a `zip` archive.
- The `zip` archive of a `.dpm` file contains a `signature.bin` file.
- The `signature.bin` is a valid raw ED25519 signature.
- The `zip` archive of a `.dpm` file contains a `key.bin` file.
- The `key.bin` is a valid raw ED25519 public key.
- The `zip` archive of a `.dpm` file contains a `manifest.json` file.
- The `signature.bin` is a valid signature of the `manifest.json` with `key.bin`.
- The `manifest.json` follows the DPM Manifest Spec.

## DPM Manifest Spec

DPM package `manifest.json` files list which files the package contains. This
contains libraries, executables, etc.

Similarly to DPM packages themselves, the `manifest.json` is intentionally simple.

- The manifest contains a `name` field with a string value.
- The manifest contains a `description` field with a string value.
- The manifest contains a `version` field with a string value.
- The manifest contains a `arch` field with a string value.
  - `arch` can be any string. It does not have to be "x86_64" or "amd64" or "aarch64".
  - This spec will allow the string to be any value, yet DPM will enforce values.
- The manifest contains a `os` field with a string value.
  - `os` can be any string. It does not have to be "linux" or "macos" or "windows".
  - This spec will allow the string to be any value, yet DPM will enforce values.
- The manifest contains a `executable` field with a map value.
  - The key to each entry in the map is a valid relative path to a file in the archive.
  - The value to each entry is a string.
  - The string must be valid hex decoding to 32 bytes.
  - The 32 bytes must be a valid BLAKE3 hash of the file named in the key.
- The manifest contains a `library` field with a map value.
  - The key to each entry in the map is a valid relative path to a file in the archive.
  - The value to each entry is a string.
  - The string must be valid hex decoding to 32 bytes.
  - The 32 bytes must be a valid BLAKE3 hash of the file named in the key.
- The manifest contains a `resource` field with a map value.
  - The key to each entry in the map is a valid relative path to a file in the archive.
  - The value to each entry is an object.
    - The object contains a field `parent` which is a string value.
      - This field can be anything according to the spec, but DPM will enforce values.
      - DPM will use this to place the files in their correct directories.
    - The object contains a field `hash` with a string value.
    - The string must be valid hex decoding to 32 bytes.
    - The 32 bytes must be a valid BLAKE3 hash of the file named in the key.
- The manifest contains a `configuration` field with a map value.
  - The key to each entry in the map is a valid relative path to a file in the archive.
  - The value to each entry is an object.
    - The object contains a field `parent` which is a string value.
      - This field can be anything according to the spec, but DPM will enforce values.
      - DPM will use this to place the files in their correct directories.
    - The object contains a field `hash` with a string value.
    - The string must be valid hex decoding to 32 bytes.
    - The 32 bytes must be a valid BLAKE3 hash of the file named in the key.
