# Release a Draft

A released draft gets its own page on the website, with every format it was released in.

## The Rules

* Each draft gets the next draft number. They start at 01 and go up by one.
* Every draft **MUST** have a PDF. Please also release the formats it was written in, such as Word or LaTeX, with the same name: `draft-ts-jordan-jcs-02.pdf`, `draft-ts-jordan-jcs-02.docx`, and, for a format made of many files, a folder such as `draft-ts-jordan-jcs-02.latex/`. See [Naming Drafts](../work-items.md#naming-drafts).
* A released draft **MUST NOT** change once it has been sent to a Working Group Last Call or a Public Review. Every change to its content goes in a new draft. See [Small Edits](#small-edits).
* Every draft **MUST** also be uploaded to the [OSTERA Portal](https://member.ostera.org/), which holds the authoritative copy.

## Steps

Follow [Every Change](README.md#every-change), with `make add-draft` at step 6. Then upload the draft to the OSTERA Portal.

Before you start, you can check the PDF, and fix what it finds: `make check-pdf FILE=~/Downloads/draft-ts-jordan-jcs-02.pdf`. See [Checking a PDF](../work-items.md#checking-a-pdf).

`make add-draft` asks for:

1. The version, suggesting the newest. Give a new one, such as `1.1`, to start a new version.
2. The path of each file of the draft. Type it, or drop the file into the terminal window. Give an empty answer when you are done. It checks each name, and copies the files only when you confirm at the end.
3. While the work item has none: its summary, and its document number, if the Secretariat has given one.
4. The date the draft was released, suggesting today.
5. What changed since the draft before it.
6. The fields from the cover page: authors, editors, Updates, Obsoletes, the Citation Format, and the keywords. It shows those of the draft before it, and asks whether to keep each. Answer `n` to give new ones.

## Example

The second draft of JCS:

```
$ make add-draft
Version (1.0, or a new one) [1.0]:

Draft 02 of version 1.0 of jcs.

Give the path of each file of the draft (the PDF, and any other formats), such as
~/Downloads/draft-ts-jordan-jcs-02.pdf. You can also drop a file into this window. A format made
of many files, such as LaTeX, is a folder. Give an empty answer when you are done.
File: ~/Downloads/draft-ts-jordan-jcs-02.pdf
File: ~/Downloads/draft-ts-jordan-jcs-02.docx
File:

The fields of draft 01 are suggested. Answer each question, or press Enter to keep the suggestion.
Released [2026-12-01]:
What changed since draft 01 (or leave it empty): Resolved the comments from the Working Group Last Call of draft 01.
Authors:
  Anders Rundgren, Individual
  Bret Jordan, Individual
  Samuel Erdtman, Spotify AB
Keep these Authors (y/n) [y]:
Editors: none
Add Editors (y/n) [n]:
Updates: none
Add Updates (y/n) [n]:
Obsoletes:
  RFC 8785, https://www.rfc-editor.org/info/rfc8785
Keep these Obsoletes (y/n) [y]:
Citation Format:
  A. Rundgren, B. Jordan, and S. Erdtman, "JSON Canonicalization Scheme (JCS)," OSTERA, ...
Keep it (change it if the date or version changed) (y/n) [y]:
Keywords: Canonicalization, Deterministic Serialization, Digital Signatures, ECMAScript, JSON
Keep them (y/n) [y]:
```

It then shows the files it will copy and the lines it will add, and asks `Write it (y/n)`.

After that, it checks the PDF, and marks each result `ok`, `LOOK`, or `CHANGE`. These are only warnings, and the draft is already added. Before the draft is sent to a Last Call or a Public Review, you can still fix the PDF (see [Small Edits](#small-edits)). Otherwise, fix them in the next draft.

## Small Edits

Adding the document number, or fixing a typo or something small in the front matter, does not need a new draft number:

* **Before the draft is sent to a Last Call or a Public Review,** the authors, the editors, or the Secretariat can change its files. Copy the new files over the old ones, with the same names, and follow [Every Change](README.md#every-change), with `make update FORCE=1` at step 6. If you changed something that is also in `registry.yaml`, such as the authors or the citation, change it there too. Then upload the new files to the OSTERA Portal.
* **After that,** the draft stays as it is. Tell the Secretariat about the edit, and it is made in the final PDF when the document is published.

If you are not sure that an edit is small, release a new draft.

## Add a Format Later

To add another format to a released draft, such as its Markdown source, copy it into the version folder with the same name, `draft-ts-jordan-jcs-02.md`, and run `make update`. Nothing changes in `registry.yaml`. The new format **MUST** have the same content as the others. If the draft has already had its Last Call or Public Review, the check warns, as a reminder.

## Start a New Version

Run `make add-draft`, and give the new version, such as `1.1`, at the first question. Its drafts start again at 01, and it keeps the work item's document number. To record when its baseline text was accepted, run `make start-doc` first, with the same short name and the new version. Otherwise, `make add-draft` records today.

Each version needs its own Working Group Last Call and Public Review.
