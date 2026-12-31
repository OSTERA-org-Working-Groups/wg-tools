# Chair Guide

How Working Group Chairs record their work items in the Working Group repository. Everything recorded there appears on the Working Group's website, at `wg.ostera.org/<wg>/`, and every Public Review is also listed at [wg.ostera.org/reviews/](https://wg.ostera.org/reviews/).

The rules are in the [OSTERA Working Methods](https://ostera.org/policies/). If this guide and the Working Methods differ, the Working Methods govern. The files and fields are described in [Work Items](../work-items.md).

## The Guides

| Guide | Use it to |
| --- | --- |
| [Add a Work Item](add-work-item.md) | Add a new work item |
| [Release a Draft](release-draft.md) | Release a draft, add a format to one, or start a new version |
| [Last Calls and Public Reviews](reviews.md) | Open, change, withdraw, or record the outcome of a Working Group Last Call or a Public Review |
| [Approval and Publication](approval-and-publication.md) | Record the document number, the approval, and the publication |

## How a Work Item Moves Forward

| Stage | Command | What happens |
| --- | --- | --- |
| Planned | `make init-doc` | Optional. The work item is recorded with only its name. |
| In Development | `make start-doc` | The Working Group accepted the baseline text. Then `make add-draft` for each draft, as often as the Working Group likes. |
| Last Call | `make last-call` | A Working Group Last Call on a draft. At least one of at least 14 days is needed before publication. |
| Public Review | `make public-review` | A Public Review on a draft, open to anyone. At least one of at least 30 days is needed before publication. |
| Approved | `make approved` | A draft was approved for publication as a final deliverable. Sending it to a Last Call or a Public Review is not this approval. |
| Published | `make published` | The Secretariat published it at [pub.ostera.org](https://pub.ostera.org/). |

The Last Call, the Public Review, and the approval are separate events. They can happen in any order, or at the same time. For example, the Working Group can approve a draft at the same meeting that sends it to Last Call and Public Review, and if no comments come in, it is published without another approval.

## What You Need

* Write access to the Working Group repository. Ask the OSTERA Secretariat.
* Git, Perl, and Make:
  * **macOS:** run `xcode-select --install` once. It installs Git and Make. Perl comes with macOS.
  * **Linux:** install `git`, `perl`, and `make` with your package manager.
  * **Windows:** install [Git for Windows](https://gitforwindows.org/), which includes Perl. Then install Make from a Command Prompt with `winget install -e --id GnuWin32.Make`, and add `C:\Program Files (x86)\GnuWin32\bin` to your `Path`. Run every command in the **Git Bash** window. Or use the Windows Subsystem for Linux, and follow the Linux steps.
* A network connection the first time you run `make` in a repository. It downloads the commands from [wg-tools](https://github.com/OSTERA-org-Working-Groups/wg-tools), and keeps a copy.

## The Commands

Run them from the root of the Working Group repository. Type `make` on its own to list them.

| Command | What it does |
| --- | --- |
| `make init-doc` | Adds a work item that is only Planned, or a new version of one |
| `make start-doc` | The same, with the date the baseline text was accepted |
| `make add-draft` | Copies a draft's files in, and records the draft. Then it checks the PDF |
| `make check-pdf FILE=<PDF>` | Checks any PDF, and changes nothing. See [Checking a PDF](../work-items.md#checking-a-pdf) |
| `make last-call` | Opens, changes, withdraws, or closes a Working Group Last Call |
| `make public-review` | The same, for a Public Review |
| `make approved` | Records the draft the Working Group approved, and when |
| `make published` | Records the publication date of a version, which is the date on its cover page |
| `make status` | Shows where each work item stands, and what it still needs |
| `make update` | Writes `SHA512SUMS`, deletes clutter such as `.DS_Store`, and checks everything |
| `make check` | Checks everything, and changes nothing |

Each question shows its suggestion in square brackets. Press Enter to take it. Before it changes anything, a command shows what it will write and asks `Write it (y/n)`. Answer `n`, and nothing changes. With more than one work item, a command asks which one, or name it, for example `make last-call ID=jcs`.

## Every Change

Every change goes on a branch and is merged with a pull request, never directly on `main`. The examples use the `jss` repository:

1. `cd jss`
2. `git status` (it should say "nothing to commit, working tree clean")
3. `git switch main`
4. `git pull`
5. `git switch -c <branch name>`
6. Run the commands the guide describes
7. `make update`, until it says "no problems found"
8. `git add -A`
9. `git commit -m "<message>"`
10. `git push -u origin <branch name>`
11. On GitHub, open a pull request, wait for the **Check work items** check to pass, and squash and merge it
12. `git switch main`
13. `git pull --prune`
14. `git branch -D <branch name>`

The other guides only give step 6.

## After You Merge

The **Work items** workflow rebuilds the website in a minute or two. Watch it on the **Actions** tab of the repository.

Whether a Last Call or Public Review is upcoming, open, closed, or withdrawn is worked out from its dates in each reader's browser. Nothing needs to change on the day it opens or closes.

## Errors, Warnings, and Notes

The **Check work items** check runs on every pull request, with the same checks as `make update`. Each problem is shown on the pull request.

* An **error** means the website would be wrong or incomplete, and the check fails. For example, `make update` was not run, a draft has no PDF, a file is named wrongly, or a released draft was changed. Fix every error before you merge.
* A **warning** does not fail the check, but read it. For example, a draft released in the future.
* A **note** is only for information. For example, a Public Review shorter than 30 days.

A problem never stops the website from being built.

## What Never Changes

* A draft never changes once it has been sent to a Last Call or a Public Review. Fix a mistake by releasing a new draft. `SHA512SUMS` records the files of every released draft, so any change is an error. Before its Last Call and Public Review, `make update FORCE=1` records a [small edit](release-draft.md#small-edits). After that, the check on the pull request fails, even with `FORCE=1`.
* A Last Call or Public Review is never deleted. End one early by withdrawing it.
* A published document never changes. Tell the Secretariat about a mistake, so that it can be corrected.
