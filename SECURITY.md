# Security policy

## Reporting a vulnerability

Please report security problems in the OfficeAPI CLI, the OfficeAPI FFI library, the install script or the license
service privately:

- Email: <officeapi@officeapi.ai>
- or, if it is enabled for this repository, GitHub's private vulnerability reporting (**Security → Report a
  vulnerability**)

Do not open a public issue for security problems. Include the version (`officeapi --version`), your operating system
and CPU, and steps or a file that reproduces the problem. If the problem needs a crafted document, attach it to the
private report rather than linking to a public location.

Please give us time to investigate before you disclose the problem publicly.

## Supported versions

Security fixes are published as new versions on the [Releases page](https://github.com/officesdk/OfficeAPI/releases).
For severe problems we may also publish an exception fix (`YYMM.MINOR.PATCH-rc.N`, marked as a pre-release) on an
older month line, for customers whose offline license covers only that month.

## Verifying downloads

- Every OfficeAPI CLI release (tag `v<version>`) includes a `SHA256SUMS` file; the install script checks it
  automatically. The SHA-256 of the font pack is listed in the README.
- The macOS executables in the OfficeAPI CLI releases are signed with a Developer ID certificate and notarized by Apple;
  the Windows executables are code-signed. `codesign -dv --verbose=2 officeapi` (macOS) or
  **Properties → Digital Signatures** (Windows) shows the signer.
- Download OfficeAPI only from this repository's Releases page or `https://officeapi.ai`.
