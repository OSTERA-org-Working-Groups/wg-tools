# Website

This explains the `06-Website` folder of every Working Group repository, which is the source of the Working Group's website at `wg.ostera.org/<wg>/`.

## Publishing

The website is built with Jekyll, using the shared [OSTERA theme](https://github.com/OSTERA-org/ostera-pages-theme), by the Deploy website workflow of [wg-tools](https://github.com/OSTERA-org-Working-Groups/wg-tools), which the Working Group repository calls from `.github/workflows/work-items.yml`. Each time the contents of the `06-Website` or `03-Work-Items` folder are changed and pushed to the `main` branch, the website is automatically rebuilt. Changes usually appear on the site within a few minutes. The website can also be rebuilt by hand from the Actions tab of the repository: choose Work items, then Run workflow.

## Files

| File | Purpose |
| --- | --- |
| `_config.yml` | Site settings, such as the Working Group name, chair, charter link, and menu |
| `_data/meetings.yml` | List of meetings shown on the Meetings page |
| `index.md` | Home page |
| `meetings.md` | Meetings page |
| `work-items.md` | Work Items page, an index of the work items |
| `reviews.json` | Every Public Review of the Working Group, as JSON, read by [wg.ostera.org/reviews/](https://wg.ostera.org/reviews/) |
| `publications.md` | Publications page |
| `404.md` | Page shown when an address on the site does not exist |

The layouts, styles, and scripts come from the theme and are not stored in this folder. Changes to them **MUST** be made in the theme repository, not in a Working Group repository, so that every Working Group site stays consistent.

## Keeping the Site Up to Date

Most updates only need a change to one file:

- To list a meeting
  - Add the meeting to `_data/meetings.yml`.
  - The meeting folder in `02-Meetings` **MUST** follow the naming rules in [Meetings](meetings.md).
- To list a work item, release a draft, or open a Working Group Last Call or Public Review
  - Use the `make` commands described in [Work Items](work-items.md), which record it in the work item's `registry.yaml` in `03-Work-Items/<short name>/`.
  - When the site is built, `work-items.pl` checks it and makes the work item's pages from it, at `/work-items/<short name>/`. Those pages and the copies of the drafts are not stored in this folder.

`_data/meetings.yml` explains its fields in the comments at the top.

## Settings

Do not set a `baseurl` in `_config.yml`. GitHub Pages sets this automatically.

When a new Working Group repository is created from the template, every `[WG_...]` placeholder **MUST** be replaced. The list of placeholders, and the files they are in, is in the comments at the top of `_config.yml`.
