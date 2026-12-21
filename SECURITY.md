# Security

## Reporting a vulnerability

Please do **not** open a public issue for a security vulnerability. Report it
privately through GitHub Security Advisories for this repository:

<https://github.com/zhongzachary/SwiftExifTool/security/advisories/new>

Include:
- the affected version or commit,
- the platform and iOS version,
- a description of the issue and its impact,
- a minimal reproducer or file sample if safe to share.

Do not include private photos, personal metadata, credentials, or other
sensitive data in a report. If a file is necessary to reproduce the issue,
create a synthetic or redacted sample.

## Scope

SwiftExifTool embeds ExifTool 13.59 and Perl 5.40.2 to parse and write file
metadata on iOS/iPadOS and macOS. Vulnerabilities in those embedded components
are in scope, as are issues in the Swift wrapper, C bridge, Perl app module,
example app, and reproducible runtime build scripts.

Reports about issues in the upstream ExifTool or Perl projects should also be
sent to their respective maintainers.
