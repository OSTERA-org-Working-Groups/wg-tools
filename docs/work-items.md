# Work Items

This explains the `03-Work-Items` folder of every Working Group repository: how drafts are named, released, and recorded, and the commands that record them. It is the same for every Working Group. The [Chair Guide](chair-guide/README.md) goes beyond it, with step by step instructions for the Chairs, such as adding a work item, releasing a draft, and opening a Working Group Last Call or a Public Review.

## Naming Drafts

Each draft document **MUST** be named as follows, where the parts in square brackets are optional. All parts **MUST** be lowercase and separated by a `-`.

```
draft-<type code>-[<author's last name>-]<short name>-<two digit draft number>.<filetype>
```

For example, `draft-ts-jordan-jcs-01.pdf` is the first draft of the Technical Specification from the author Jordan with the short name `jcs`. The type code is the type of document the work item is expected to have when it is published. The type codes are listed at [pub.ostera.org/about/](https://pub.ostera.org/about/).

## Subfolders

Each work item **MUST** be located in its own subfolder, named with the work item's short name in lowercase, for example `jcs`. That subfolder holds the work item's `registry.yaml` and a folder for each version. Version folders **MUST** be named "v" followed by the version number, for example `v1.0`. The version folders hold only the documents.

```
jcs/
  registry.yaml
  v1.0/
    SHA512SUMS
    draft-ts-jordan-jcs-01.pdf
    draft-ts-jordan-jcs-02.docx
    draft-ts-jordan-jcs-02.latex/
      main.tex
      figures/
    draft-ts-jordan-jcs-02.pdf
```

Each version folder also has a `SHA512SUMS` file with the SHA-512 sum of every draft in it. It is written by `make add-draft` and `make update` (see [Commands](#commands)), never by hand.

## Document Development

Working Groups can use any authoring tool they want, such as Google Docs, LaTeX, Markdown, or Word.

Regardless of the tool a Working Group uses, a copy of every released draft (in PDF, an editable format, or both) **MUST** also be uploaded to the [OSTERA Portal](https://member.ostera.org/), which holds the authoritative copy.

Draft documents are not final deliverables. When a document is approved for publication, it is published at [pub.ostera.org](https://pub.ostera.org/), not in the Working Group repository.

## Draft Releases

A Working Group can release drafts as often as it would like. Each release of a draft document **MUST** have its own draft number. Draft numbers **MUST** start at 01 and **MUST** increase by one with each release. All file formats of the same release **MUST** use the same draft number.

Every released draft **MUST** include a PDF. Working Groups are encouraged to also release the formats the draft was written in, such as Word or Markdown, with the same name, for example `draft-ts-jordan-jcs-02.pdf` and `draft-ts-jordan-jcs-02.docx`. A format made of many files, such as LaTeX, is a folder named the same way, with the format as its extension, for example `draft-ts-jordan-jcs-02.latex/`. The website offers every format of each draft for download. A format that is a folder is offered as a ZIP file.

When a Working Group starts a new version of a document, for example v1.1 or v2.0, its drafts **MUST** be in a new folder named for the new version, and the draft numbers **MUST** start again at 01.

The contents of a given released draft **MUST NOT** be changed after it has been sent to a Working Group Last Call or a Public Review. All changes **MUST** be in a new draft with a new draft number. Before that, a small edit, such as adding the document number or fixing a typo, does not need a new draft number. See [Small Edits](chair-guide/release-draft.md#small-edits).

## Commands

Everything in `registry.yaml` that changes from day to day is written by a command, so it does not need to be edited by hand. Run each command from the root of the repository. They need Perl and Make (see the [Chair Guide](chair-guide/README.md#what-you-need) for how to get them). Typing `make` on its own lists them.

| Command | What it does |
| --- | --- |
| `make init-doc` | Adds a work item that is only Planned. It asks for the short name, full name, and version, and writes the work item's folder, its version folder, and `registry.yaml`. For an existing work item, it adds a new version. |
| `make start-doc` | The same, and also asks for the date the baseline text was accepted (suggesting today), which starts In Development. For a version that already exists, it records or changes that date. You do not need to run `make init-doc` first. |
| `make add-draft` | Adds a draft. It asks for the version (a new version is allowed), and for the path of each file of the draft, checks their names, and copies them into the version folder. Then it asks for the draft's fields, suggesting those of the draft before it, and the date it was released, suggesting today. At the end, it checks the PDF, as `make check-pdf` does. |
| `make check-pdf` | Checks any PDF on your computer, and changes nothing, for example `make check-pdf FILE=~/Downloads/draft-ts-jordan-jcs-02.pdf`. See [Checking a PDF](#checking-a-pdf). |
| `make last-call` | Opens a Working Group Last Call on a draft. It asks for the draft number (suggesting the latest), the first day (suggesting today), and the last day (suggesting 14 days later). If the draft already has one, it changes its dates, withdraws it, or records its outcome. |
| `make public-review` | The same, for a Public Review, suggesting 30 days. |
| `make approved` | Records the draft that was approved for publication as a final deliverable, and the date (suggesting today). |
| `make published` | Records the publication date of the version, which is the date on its cover page (suggesting today). It must be after its last Last Call or Public Review closed. |
| `make status` | Shows where each work item stands, and what it still needs before it can be published. |
| `make update` | Deletes files that some computers leave behind, such as `.DS_Store`, writes `SHA512SUMS` in the folder for each version, and checks everything. Run it before you commit. |
| `make check` | Checks everything, without changing anything. |

The commands work on the newest version, or ask which version when it matters, and ask which work item when there is more than one. You can also name it, for example `make last-call ID=jcs`. Each command shows what it will write, and changes `registry.yaml` only when you confirm. Then it checks everything, and says what to fix.

If a file of a released draft was changed or deleted after it was added to `SHA512SUMS`, `make update` reports an error, because a released draft normally does not change. Put the original back, or, if it is a [small edit](chair-guide/release-draft.md#small-edits), run `make update FORCE=1`, which records the change in `SHA512SUMS`.

## The Work Item Registry

Each work item's `registry.yaml` is the one place where everything about it is recorded: its name, its number, and each version with its dates and its drafts and their Working Group Last Calls and Public Reviews. The website is built from it: the Work Items page, a page for each draft with the work item's progress and Review History, and the list of all Public Reviews at [wg.ostera.org/reviews/](https://wg.ostera.org/reviews/). The Chairs keep it up to date with the commands above, and the site is rebuilt automatically whenever it changes.

```
name: "JSON Canonicalization Scheme (JCS)"
number: "OSTERA TS 1000"
type: TS
summary: "Defines a canonical representation of JSON data, so that hashing and signing produce consistent results."

versions:
  - version: "1.0"
    started: 2026-09-15
    approved:
      draft: "02"
      date: 2026-11-20
    published:
    drafts:
      - draft: "01"
        released: 2026-10-01
        authors:
          - name: "Anders Rundgren"
            affiliation: "Individual"
          - name: "Bret Jordan"
            affiliation: "Individual"
          - name: "Samuel Erdtman"
            affiliation: "Spotify AB"
        obsoletes:
          - id: "RFC 8785"
            url: "https://www.rfc-editor.org/info/rfc8785"
        citation: 'A. Rundgren, B. Jordan, and S. Erdtman, "JSON Canonicalization Scheme (JCS)," OSTERA, Geneva, Switzerland, OSTERA TS 1000, ver. 1.0, Nov. 24, 2026. [Online]. Available: https://pub.ostera.org/jcs/'
        keywords:
          - "Canonicalization"
          - "Deterministic Serialization"
          - "Digital Signatures"
          - "ECMAScript"
          - "JSON"
        last_call:
          opens: 2026-10-02
          closes: 2026-10-16
          outcome: "https://github.com/OSTERA-org-Working-Groups/jss/issues/12"
      - draft: "02"
        released: 2026-11-04
        changes: "Addressed the comments from the Working Group Last Call of draft 01."
        authors:
          - name: "Anders Rundgren"
            affiliation: "Individual"
          - name: "Bret Jordan"
            affiliation: "Individual"
          - name: "Samuel Erdtman"
            affiliation: "Spotify AB"
        obsoletes:
          - id: "RFC 8785"
            url: "https://www.rfc-editor.org/info/rfc8785"
        citation: 'A. Rundgren, B. Jordan, and S. Erdtman, "JSON Canonicalization Scheme (JCS)," OSTERA, Geneva, Switzerland, OSTERA TS 1000, ver. 1.0, Nov. 24, 2026. [Online]. Available: https://pub.ostera.org/jcs/'
        keywords:
          - "Canonicalization"
          - "Deterministic Serialization"
          - "Digital Signatures"
          - "ECMAScript"
          - "JSON"
        last_call:
          opens: 2026-11-24
          closes: 2026-12-08
        public_review:
          opens: 2026-11-24
          closes: 2026-12-24
```

In this example, the Working Group approved draft 02 on 2026-11-20, before its Working Group Last Call and Public Review, which run at the same time. If they bring no comments, draft 02 can be published without another approval.

The fields of the work item are:

| Field | Required | Description |
| --- | --- | --- |
| `name` | Yes | The full name of the work item, with its short name in parentheses. |
| `number` | No | The document number from the Secretariat, for example `OSTERA TS 1000`. Leave it empty until the Secretariat assigns one. `make add-draft` asks for it, or add it by hand if there will not be another draft. |
| `type` | Once there is a draft | The type code the document is expected to have when it is published, for example `TS`. `make add-draft` takes it from the name of the first draft. |
| `summary` | Once there is a draft | One sentence describing the work item. `make add-draft` asks for it. |
| `versions` | Yes | Each version, oldest first, with the fields below. |

The fields of each version are:

| Field | Required | Description |
| --- | --- | --- |
| `version` | Yes | The version number, always in double quotes, for example `"1.0"`. |
| `started` | Once there is a draft | The date the baseline text was accepted, in `yyyy-mm-dd` format. Set it with `make start-doc`. If it is empty when the first draft is added, `make add-draft` sets it to that day. |
| `approved` | No | The draft the Working Group approved as a final deliverable (`draft:`, such as `"02"`), and the date (`date:`, in `yyyy-mm-dd` format). Set it with `make approved`. Its date is also the date in the published document. |
| `published` | No | The publication date, in `yyyy-mm-dd` format. It is the date on the cover page of the published document. It can be later than the approval, and it must be after the last Last Call or Public Review closed. Set it with `make published`, once the document is published. |
| `drafts` | Yes | Each released draft of the version, oldest first, with the fields below, or `[]` before the first draft. |

The fields of each draft are:

| Field | Required | Description |
| --- | --- | --- |
| `draft` | Yes | The two digit draft number, in double quotes, for example `"01"`. The files are not listed: every file in the version folder with that draft number is one of its formats. |
| `released` | Yes | The date the draft was released, in `yyyy-mm-dd` format. |
| `changes` | No | What changed since the previous draft. |
| `authors` | At least one of the two | Each author, with `name` (the full name) and `affiliation`, in the order of the cover page. |
| `editors` | At least one of the two | Each editor, with `name` (the full name) and `affiliation`, in the order of the cover page. A document can be written by its authors, or by the Working Group with editors, or both. |
| `supplement_to` | Only for a Supplement | The document it supplements, with `id`, for example `"OSTERA TS 1001"`, and `url` (optional, starting with `https://`). |
| `updates` | No | The documents on the cover page's Updates line, each with `id` and `url` (optional, starting with `https://`). |
| `obsoletes` | No | The documents on the cover page's Obsoletes line, each with `id` and `url` (optional, starting with `https://`). |
| `citation` | For publication | The Citation Format, exactly as on the cover page. Because it contains double quotes, it is in single quotes, as in the example. |
| `keywords` | For publication | The Keywords, one per line, up to 6, in any order. The website shows them in alphabetical order. |
| `last_call` | No | The draft's Working Group Last Call, with the fields below. A draft has at most one; a second Last Call is held on a new draft. Set it with `make last-call`. |
| `public_review` | No | The draft's Public Review, with the fields below. A draft has at most one; a second Public Review is held on a new draft. Set it with `make public-review`. |

`authors`, `editors`, `supplement_to`, `updates`, `obsoletes`, `citation`, and `keywords` come from the draft's cover page, and may change from one draft to the next. `make add-draft` suggests them from the draft before, so only what changed needs a new answer. A draft without `citation` or `keywords` gets a warning, because it cannot be published without them.

The fields of each Working Group Last Call and Public Review are:

| Field | Required | Description |
| --- | --- | --- |
| `opens` | Yes | The first day, in `yyyy-mm-dd` format. |
| `closes` | Yes | The last day, in `yyyy-mm-dd` format. |
| `withdrawn` | No | The date it was ended early, in `yyyy-mm-dd` format, if it was. |
| `outcome` | No | The outcome, either as a link starting with `https://`, such as an issue that summarizes the comments and how they were resolved, or as a short text in double quotes, such as `"No comments received."`. The Review History shows a link as Outcome, and a text after "Outcome:". |
| `recorded` | No | The date it was added to the registry, in `yyyy-mm-dd` format. It is only needed if it was added after it was held. This will then show up in the Review History. |

## Stages

The stage of each version is not written in `registry.yaml`. It is worked out from the dates, so it never needs to be changed by hand. The website shows the six stages as a progress bar on each draft page, and marks each one on its own:

| Stage | Reached when |
| --- | --- |
| Planned | The work item is in `registry.yaml`. This stage is optional, and is always marked as done. |
| In Development | `started` has a date, or the version has a draft. |
| Last Call | A Working Group Last Call has opened: its dates are set, and today is on or after its first day. |
| Public Review | A Public Review has opened, in the same way. |
| Approved | The Working Group approved the latest draft (`approved`). |
| Published | `published` has a date. |

A Working Group Last Call, a Public Review, and the approval are separate events, which can happen in any order, or at the same time. The Working Group can approve a draft before its Last Call and Public Review, for example at the same meeting that sends it to them, and if they bring no comments, it can be published without another approval. When a new draft is released, the stage is worked out from the new draft: it is In Development until the new draft has its own Last Call, Public Review, or approval.

The stage shown for a work item, on the Work Items page and its draft pages, is the first of these that applies: Published, an open Public Review or Last Call of the latest draft, the approval of the latest draft, an upcoming Last Call or Public Review, the Last Call or Public Review that opened last, In Development, and Planned.

## Working Group Last Calls and Public Reviews

Before a work item can be published, it **MUST** go through at least one 14 day Working Group Last Call and at least one 30 day Public Review. They can be on any draft of the version, in any order, or at the same time: shorter Last Calls and Public Reviews are allowed along the way, and the last draft does not need its own, as long as the ones before it meet these requirements. These requirements are defined in the [OSTERA Working Methods](https://ostera.org/policies/); if this README and the Working Methods differ, the Working Methods take precedence.

The Chairs open and manage them with `make last-call` and `make public-review`. Run the same command again to extend one (change its dates), to end it early (withdraw it), or, when it closes, to record its outcome. If a Last Call or Public Review brings changes, release a new draft with `make add-draft`, and give it its own Last Call, Public Review, or approval if needed.

The status shown on the website (upcoming, open, closed, or withdrawn) is worked out from the dates in each reader's browser, so nothing needs to change on the day a Last Call or Public Review opens or closes.

## Checking

Every pull request that changes this folder is checked automatically, and so is every push to main when the site is rebuilt. Each problem is shown on the pull request or on the workflow run. An **error** means the website would be wrong or incomplete, for example `make update` was not run, a draft has no PDF, or a draft is not in `registry.yaml`, and it makes the check on the pull request fail. A **warning**, for example a draft released in the future, does not. A **note**, for example a Public Review shorter than 30 days, is only for information. The check also reports a draft that was changed or deleted after its Working Group Last Call or Public Review, and a Last Call or Public Review that was removed. A problem never stops the website from being built.

To run the check on its own, without changing anything, run `make check`. To also compare with the main branch on GitHub, run `git fetch` and then `make check BASE=origin/main`.

### Checking a PDF

`make check-pdf` checks a PDF with the same checks that the Secretariat uses before it publishes a document. It changes nothing, and it does not send the PDF anywhere. The file can be anywhere on your computer:

```
make check-pdf FILE=~/Downloads/draft-ts-jordan-jcs-02.pdf
```

It compares the cover page with `registry.yaml`, and the Notice, Copyright, Document Status, and other standard sections with the current official OSTERA text. It also looks for text from the template that was not filled in, wrong page numbers in the table of contents, links to private files, and comments that were left in the PDF. Each line starts with one of these:

| Mark | Meaning |
| --- | --- |
| `ok` | It is right |
| `LOOK` | It may be right, so please look at it |
| `CHANGE` | It is wrong, and has to be fixed before the document can be published |

**These are only warnings. They never stop a draft.** It is easier to fix them in the next draft than just before publication. `make add-draft` shows them at the end, and each pull request that adds a PDF shows them too.

A PDF whose name starts with `draft` is checked as a draft. To see what it still needs before it can be published, add `STAGE=final`. If the short name is not in the name of the file, add it, such as `ID=jcs`.

The first time, it downloads the checks (about 8 MB). After that, it only downloads them when they change.
