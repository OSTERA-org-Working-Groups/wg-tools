# OSTERA Working Group Tools

This repository holds what every Working Group repository shares, so that it is kept in one place and changed once for every Working Group:

* the `make` commands that Chairs use to record work items, drafts, Working Group Last Calls, Public Reviews, approvals, and publications
* the GitHub workflows that check every pull request and build every Working Group website
* the documentation of the folders of a Working Group repository

The layouts, styles, and scripts of the websites are shared the same way, in the [OSTERA theme](https://github.com/OSTERA-org/ostera-pages-theme).

## Contents

| File | Purpose |
| --- | --- |
| `work-items.pl` | The script behind every command. It checks `03-Work-Items`, changes `registry.yaml` when a command asks it to, and prepares the website. It needs only Perl. The checks of a PDF are not in it: it downloads them (see [The Checks of a PDF](#the-checks-of-a-pdf)). |
| `tools.mk` | The `make` commands. A Working Group's `Makefile` downloads it with `work-items.pl`, and includes it. |
| `.github/workflows/check.yml` | The check of `03-Work-Items`, and of the PDFs of new drafts, on each pull request of a Working Group repository |
| `.github/workflows/pages.yml` | The build and publication of each Working Group website |
| `.github/workflows/test.yml` | The tests of this repository |
| `docs/` | The documentation of the folders of a Working Group repository, linked from the README in each folder, and the Chair Guide |
| `tests/run.sh` | Runs every command on a small Working Group repository, including the examples in `docs/work-items.md` |

## How a Working Group Repository Uses It

Each Working Group repository, created from [wg-template](https://github.com/OSTERA-org-Working-Groups/wg-template), holds only three small files that point here, and none of them needs to change when this repository changes:

* `.github/workflows/work-items.yml` calls `check.yml` and `pages.yml` from this repository, at a version such as `@v1`
* `Makefile` reads that version from `work-items.yml`, downloads `tools.mk` and `work-items.pl` at that version into `.wg-tools/<version>/`, which git ignores, and includes `tools.mk`. It downloads them again once a day, or right away with `make tools`, and works offline with the copy it already has.
* The README in each folder links to the documentation in `docs/`, at the same version

So the commands on a Chair's computer and the checks on GitHub are always the same version.

## The Checks of a PDF

`make check-pdf`, `make add-draft`, and the check of each pull request look for mistakes in the PDF of a draft. The checks are not in this repository. They are in pubcheck, in the [publications](https://github.com/OSTERA-org/publications) repository, which is the program that the Secretariat uses to publish. So there is only one set of checks, and a Chair and the Secretariat always see the same result.

GitHub builds pubcheck each time it changes. `work-items.pl` downloads it into `.wg-tools/pubcheck/`, checks its SHA-512 sum, and downloads it again only when there is a newer one. A new check needs no change here, and no new `v1`. What it finds is only a warning, and never stops a draft.

## Versions

Working Group repositories use a major version, such as `v1`, which is a tag that moves to each new release that works with their existing files.

* A change that works with existing `registry.yaml` files and folders, such as a fix, a new check, or a new command, is a new release of the same major version, for example `v1.4.0`. Moving the `v1` tag to it gives it to every Working Group at once: on GitHub at their next build, and on Chairs' computers within a day.
* A change that needs the Working Groups to change their files, such as a new field in `registry.yaml`, is a new major version, `v2`. Each Working Group moves to it when its files are ready, by changing `@v1` to `@v2` in the two `uses:` lines of its `work-items.yml`, and `v1` to `v2` in the links of its folder READMEs.

To release, after the Test workflow passes on `main`:

```
git tag v1.4.0
git tag -f v1
git push origin v1.4.0
git push -f origin v1
```

Test a change before releasing it by pointing a Working Group repository at a branch instead: in a branch of that repository, change `@v1` to `@<branch name>` in its `work-items.yml`, and run `make tools`.

## Documentation

| Document | Explains |
| --- | --- |
| [Work Items](docs/work-items.md) | `03-Work-Items`: naming, releasing, and recording drafts, the commands, the registry, and the stages |
| [Meetings](docs/meetings.md) | `02-Meetings`, and listing meetings on the website |
| [Liaisons](docs/liaisons.md) | `04-Liaisons`, and naming liaison statements |
| [Marketing Materials](docs/marketing-materials.md) | `05-Marketing-Materials` |
| [Website](docs/website.md) | `06-Website`, and how the website is built |
| [Chair Guide](docs/chair-guide/README.md) | Step by step instructions for Working Group Chairs: work items, drafts, Working Group Last Calls, Public Reviews, approval, and publication |

<!-- BEGIN STANDARD TEXT -->

## Participating

Participation is open to OSTERA members. However, anyone may comment on a draft during its Public Review. See [How to Participate](https://wg.ostera.org/participate/), and read the [Contributing Guidelines](https://github.com/OSTERA-org-Working-Groups/.github/blob/main/CONTRIBUTING.md) before you open an issue or a pull request.

## Public Repositories

These repositories are public. Materials that are confidential to OSTERA members **MUST NOT** be stored in them, or anywhere else on GitHub. They **MUST** instead be stored in the [OSTERA Portal](https://member.ostera.org/).

## Publications

Approved documents are published at [pub.ostera.org](https://pub.ostera.org/), not in the Working Group repositories.

## Policies

The official OSTERA policies, including the IPR and Copyright Policy, the Working Methods, and the Code of Conduct, are published at [ostera.org/policies/](https://ostera.org/policies/).

## Intellectual Property

Anything you submit to OSTERA, such as an issue, a pull request, a comment, or an email, is a contribution under the [OSTERA IPR and Copyright Policy](https://ostera.org/policies/), and by submitting it you agree to that policy. Do not submit anything you do not have the right to contribute.

If you have knowledge of intellectual property rights, including patents, copyrights, trademarks, and service marks, for software or text, the use of which may be required to implement or publish any of the work items being considered, please disclose it by following the instructions at [ostera.org/ipr/](https://ostera.org/ipr/) or contact the Secretariat at [secretariat@ostera.org](mailto:secretariat@ostera.org).

## Code of Conduct

All participants are expected to follow the OSTERA [Code of Conduct](https://github.com/OSTERA-org-Working-Groups/.github/blob/main/CODE_OF_CONDUCT.md).

## Questions

For general questions about OSTERA, visit [OSTERA.org](https://ostera.org/) or contact the Secretariat at [secretariat@ostera.org](mailto:secretariat@ostera.org).

<!-- END STANDARD TEXT -->

## License

See [LICENSE.md](LICENSE.md).
