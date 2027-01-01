# Install HELICS

Installs HELICS from a release by default.

`version` input can be used to set what the version should start with (e.g. v2, v3), and `prefix` can be used to specify the full path for where to install HELICS.

The `version` output contains the version tag that was installed, and the `prefix` output contains the HELICS install prefix.

To test a development version, pass a branch name or a full commit SHA as `ref`:

```yaml
- uses: gmlc-tdc/helics-action/install@main
  with:
    ref: main
```

This builds the requested revision of GMLC-TDC/HELICS from source, ignoring
`version` and `build_from_source`. The `version` output is the resolved commit
SHA. Use a trusted commit SHA for reproducible builds.
