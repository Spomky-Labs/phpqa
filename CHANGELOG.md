# Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]

### Added

- Ghostscript (`gs`). ImageMagick runs it to read a PDF, so Imagick listed PDF among its formats and
  failed on every PDF it was given (`FailedToExecuteCommand 'gs'`): a test of code that splits or
  renders a PDF could not run in the image.
- The ImageMagick command line (`magick`), for code that converts images in a separate process rather
  than through Imagick, such as a rasterizer that keeps Ghostscript out of the PHP process.
- GnuPG (`gpg`, with `gpg-agent`), for code that signs or encrypts in OpenPGP by running `gpg`, such
  as Symfony Mime's `PgpSigner` and `PgpEncrypter`: their tests could not run in the image.
- PHP 8.6 images (`8.6`, `8.6-amd64`, `8.6-arm64`, `8.6-<sha>`), built and tested like 8.2 to 8.5.
  A failure on 8.5 now fails the run: the version allowed to fail is the next one, 8.7.
- From PHP 8.6 on, amqp, apcu, imagick, pcov, redis and xdebug are each tried alone and left out
  while no stable release of theirs builds there, `/tools/extensions-left-out.txt` naming those an
  image lacks. mbstring is installed by the image, the official one compiling it in up to 8.5 only.
  From 8.6 on, PHP is thread-safe (ZTS), as the official `php:X.Y-cli` image is from that version.
- PHP 8.7 images, allowed to fail. `scripts/php-base-version.sh` builds them on `php:8.7-rc-cli`
  while 8.7 is in pre-release and on `php:8.7-cli` once it is out; before the first alpha, Docker
  Hub has neither and the 8.7 jobs fail.
- Mago 1.50.0 (`/tools/mago`), the formatter, linter and analyzer of Carthage Software.
  Static musl binary, amd64 and arm64, pinned by the `MAGO_VERSION` build argument.
  The image carried Mago 1.46.0 through `jakzal/phpqa`; the lean rewrite dropped it.

### Changed - Lean Docker image (3.2 GB → ~0.8 GB, 689 MB → ~150 MB compressed)

- The image is no longer based on `jakzal/phpqa`. It is a two-stage build on the official
  `php:X.Y-cli` image, with a `debian:slim` runtime stage that only contains the PHP binary,
  the compiled extensions, the QA tools and their runtime libraries (no compiler, no headers,
  no PHP sources, no unused toolbox tools).
- PHP extensions are installed with `install-php-extensions` (build deps are purged in the
  same layer); PIE and `docker-php-source` are gone.
- Only the tools used by the Castor tasks are installed: PHPStan (+ extensions), ECS, Rector,
  Deptrac, Infection, PHPUnit 10-13 PHARs (`phpunit` points to the newest one the PHP
  version supports), PHPUnit helper libraries, parallel-lint,
  composer-normalize. Identical files across tools are hard-linked to save space.
- The `/tools/.composer/vendor-bin/{phpstan,phpunit,...}` layout is preserved, so project
  configurations referencing it keep working.
- `XDEBUG_MODE` now defaults to `off` (the CI sets `coverage` for test jobs).
- `date.timezone` is `UTC` (was `Europe/London`).
- Removed: `ast` extension, `graphviz`, `make`, PIE, and every jakzal toolbox tool that the
  Castor tasks do not call (psalm, phpmd, phpcs, behat, codeception, ...).

### Fixed

- Two runs on main no longer overlap. Both pushed the same `<version>-<arch>` tags, and each manifest
  assembled whatever those tags held when it ran: merging two pull requests a few seconds apart left
  `8.2` on arm64 with the image of the older commit, without Ghostscript or ImageMagick. The runs of
  a branch now wait for one another, and a new commit of a pull request cancels the run of the one
  before.
- A pull request no longer publishes anything. It pushed its images and moved the published tags
  (`8.5`, `latest`, ...) before anyone had merged it. It now builds two versions, the oldest and the
  newest released one (Docker Hub publishes `php:X.Y-cli`), for amd64 only, loads them into the
  runner and runs `tests/test-image.sh` on them (which takes a local image as its second argument).
  arm64, the other versions, the manifests and the tags are left to main, the weekly build and a
  manual run. The versions are listed once, in the `prepare` job, instead of in each matrix.
- The build cache works. `docker buildx build` in a `run` step had no access to the cache of GitHub
  Actions, so `--cache-to=type=gha` wrote nothing and every build compiled every extension again
  (about four of its five minutes). `crazy-max/ghaction-github-runtime` hands it that access, and
  each version and architecture keeps a cache of its own instead of replacing the others'. The weekly
  build reads no cache, so it still installs the packages of the week.
- `castor` is now installed as a static binary, so it also works on the PHP 8.2 and 8.3
  images (the PHAR requires PHP >= 8.4 and was broken there).

### Added - Centralized CI/CD System

#### 🔄 Reusable Castor Tasks
- **NEW:** `.castor/phpqa.php` - Centralized Castor tasks for all projects
- All QA tasks now available in `qa:` namespace
  - `qa:phpunit` - Run PHPUnit with coverage
  - `qa:phpstan` / `qa:phpstan-baseline` - Static analysis
  - `qa:ecs` / `qa:ecs-fix` - Coding standards
  - `qa:rector` / `qa:rector-fix` - Automated refactoring
  - `qa:deptrac` - Architecture validation
  - `qa:lint` - PHP syntax checking
  - `qa:infect` - Mutation testing
  - `qa:validate` - Composer validation
  - `qa:check-licenses` - License compatibility check
  - `qa:js` - JavaScript tests
  - `qa:prepare-pr` - Prepare code for pull request
  - `qa:all` - Run all QA checks
  - `qa:install` - Install dependencies
  - `qa:update-image` - Update PHPQA Docker image
  - `qa:exec` - Execute arbitrary QA command
- Application tasks in `app:` namespace
  - `app:console` - Run Symfony console commands
- Configuration system via `.phpqa-config.php`
  - Optional configuration with sensible defaults
  - Support for library, bundle, and application projects
  - Customizable per project needs

#### ⚙️ Reusable GitHub Actions Workflow
- **NEW:** `.github/workflows/reusable-ci.yml` - Single workflow for all projects
- Configurable via workflow inputs
- Support for multiple PHP versions (matrix)
- Experimental PHP version support
- Optional features:
  - Lowest dependencies testing
  - Mutation testing (Infection)
  - Architecture checks (Deptrac)
  - License validation
  - Exported files verification
  - JavaScript tests
- Parallel job execution for faster CI
- Dependency caching

#### 📚 Documentation
- **NEW:** `INTEGRATION.md` - Complete integration guide
  - Step-by-step setup instructions
  - Configuration options reference
  - Migration guide for existing projects
  - Troubleshooting section
  - Examples for different project types
- **NEW:** `ARCHITECTURE.md` - Architecture documentation
  - Project structure explanation
  - Component descriptions
  - Data flow diagrams
  - Extension guidelines
  - Best practices
- **NEW:** `examples/` directory with ready-to-use templates
  - `.phpqa-config-library.php` - Library/bundle configuration
  - `.phpqa-config-application.php` - Application configuration
  - `castor-library.php` - Minimal castor.php for libraries
  - `castor-application.php` - Extended castor.php for applications
  - `ci-library.yml` - GitHub Actions for libraries
  - `ci-application.yml` - GitHub Actions for applications
  - `README.md` - Examples documentation

#### 🛠️ Automation Tools
- **NEW:** `scripts/migrate-project.sh` - Automated migration script
  - Backs up existing configuration
  - Creates appropriate `.phpqa-config.php`
  - Generates castor.php with correct imports
  - Sets up GitHub Actions workflow
  - Provides migration summary

#### 📖 Updated Documentation
- Updated main `README.md` with Quick Start section
- Added links to integration guide
- Documented centralized approach benefits

### Benefits

✅ **Centralization**
- Single source of truth for QA tasks
- Updates benefit all projects immediately
- Consistent tooling across organization

✅ **Simplicity**
- Minimal configuration per project
- Optional `.phpqa-config.php` with smart defaults
- No code duplication

✅ **Flexibility**
- Support for different project types
- Customizable per project
- Extensible with project-specific tasks

✅ **Maintainability**
- One place to update QA processes
- Automated migration for existing projects
- Clear separation of concerns

✅ **Performance**
- Parallel CI job execution
- Shared Composer cache
- Docker image reuse

### Migration Guide

For existing projects, see [INTEGRATION.md](INTEGRATION.md) or use the migration script:

```bash
./scripts/migrate-project.sh /path/to/your/project library
```

### Breaking Changes

None. This is an additive feature that doesn't affect existing Docker image usage.

Projects can continue using the Docker image directly without adopting the centralized tasks.

---

## Previous Releases

See git history for changes to the Docker image and previous versions.
