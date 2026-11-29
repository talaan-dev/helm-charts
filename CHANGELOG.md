# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow
[Semantic Versioning](https://semver.org/).

## talaan-0.3.1 - 2026-11-30

### Fixed
- `--set suffix=dc=example,dc=org` was silently split by Helm at the comma (the suffix became
  `dc=example`). The chart now refuses to render and shows the escaped form. Found by the
  Keycloak integration test on a real cluster.

### Added
- Artifact Hub verified-publisher metadata, pushed as `:artifacthub.io` with each release.

## talaan-0.3.0 - 2026-11-29

### Changes
- talaan chart 0.3.0: `replicaCount` (pod 0 primary, others read replicas), `-primary` and `-headless` Services, `additionalSuffixes`, `security`, `limits`, `acl` values; Artifact Hub annotations; dashboard and alerts updated.

## talaan-0.2.0 - 2026-11-29

### Added
- Grafana dashboard, PrometheusRule, ServiceMonitor labels.

## talaan-0.1.0 - 2026-11-29

### Added
- First chart.
