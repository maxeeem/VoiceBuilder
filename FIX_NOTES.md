This archive replaces the broken Xcode project with a simpler valid project file.

Important:
- The local Swift package is included in `Packages/VoiceBuilderCore`, but it is not yet attached to the app target.
- I removed the malformed local package reference that was causing Xcode to crash on open (`XCLocalSwiftPackageReference group`).
- Next pass should either wire the package in cleanly from Xcode, or regenerate the project with a trusted generator such as XcodeGen/Tuist on macOS.
