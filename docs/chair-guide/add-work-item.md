# Add a Work Item

A new work item gets a folder, `03-Work-Items/<short name>/`, with a `registry.yaml`, and a row on the Work Items page of the website.

## Before You Start

* **Short name:** lowercase letters and digits, starting with a letter, such as `jcs`. It is the folder name, part of every draft's file name, and part of the website addresses, including `pub.ostera.org/<short name>/` once published. It cannot change later.
* **Full name:** with the short name in capitals in parentheses, such as `JSON Canonicalization Scheme (JCS)`.
* **Type code:** the type of document it will be when published, such as `TS`. See [pub.ostera.org/about/](https://pub.ostera.org/about/). It is part of each draft's file name, and `make add-draft` takes it from there.

## Steps

Follow [Every Change](README.md#every-change), with one of these at step 6:

* **Only Planned**, with nothing but its name: `make init-doc`
* **In Development**, once the Working Group accepted the baseline text: `make start-doc`

Both ask for the short name, the full name, and the version (suggesting 1.0). `make start-doc` also asks for the date the baseline text was accepted (suggesting today). For a work item that is only Planned, run `make start-doc` later with the same short name to record that date.

If the first draft is ready, run `make add-draft` next, in the same branch. See [Release a Draft](release-draft.md).

## Example

```
$ make start-doc
Short name of the work item, lowercase letters and digits, starting with a letter, such as jcs: jcs

A new work item, jcs.
Full name, with the short name in parentheses, such as JSON Canonicalization Scheme (JCS): JSON Canonicalization Scheme (JCS)
Version [1.0]:
Date the baseline text was accepted [2026-11-26]: 2026-09-15

This will create 03-Work-Items/jcs/v1.0/ and 03-Work-Items/jcs/registry.yaml:

name: "JSON Canonicalization Scheme (JCS)"
number:
type:
summary:

versions:
  - version: "1.0"
    started: 2026-09-15
    approved:
    published:
    drafts: []

Create it (y/n) [y]:

wrote 03-Work-Items/jcs/registry.yaml
The stage is In Development. When the first draft is ready, run make add-draft.
```

`type` and `summary` stay empty until the first draft. `make add-draft` fills them in. The version folder holds an empty `.gitkeep` file, so git keeps it until it has a draft.
