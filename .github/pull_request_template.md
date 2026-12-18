<!-- Describe the change and why it is needed. Lead with the behavior, not the implementation. -->

## Compatibility

<!-- Tick what applies. See COMPATIBILITY.md. -->

- [ ] No change a renderer could notice
- [ ] C++ API or ABI changes (`SLANGKIT_ABI_VERSION` updated if exported layout or signatures change)
- [ ] A shared Slang module changes (`k*InterfaceVersion` updated if existing code can break, `k*InterfaceRevision` for an addition, and the `Module interfaces:` line in `CHANGELOG.md`)
- [ ] `skc`, environment variables, the parameter schema or the install layout change
- [ ] `CHANGELOG.md` updated, or left for a maintainer

## Verification

<!-- What you ran, and on which platform and compiler. Mention tint if the generated WGSL changes. -->
