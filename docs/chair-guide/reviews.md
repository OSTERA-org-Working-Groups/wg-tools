# Last Calls and Public Reviews

A Working Group Last Call and a Public Review are recorded on a draft. Each appears in the progress and Review History on the work item's pages, and every Public Review is also listed at [wg.ostera.org/reviews/](https://wg.ostera.org/reviews/). Anyone may comment during a Public Review, even if they are not a member of OSTERA.

## The Rules

* Before a version is published, at least one of its drafts **MUST** have had a Working Group Last Call of at least 14 days, and at least one a Public Review of at least 30 days (Working Methods). Shorter ones are allowed along the way.
* They can be on any draft, in any order, or at the same time.
* A draft has at most one Last Call and one Public Review. Another one needs a new draft.
* A recorded Last Call or Public Review is never deleted. End one early by withdrawing it.

## Steps

Follow [Every Change](README.md#every-change), with `make last-call` or `make public-review` at step 6.

**To open one**, it asks for the draft (suggesting the latest), the first day (suggesting today), and the last day (suggesting 14 or 30 days later). It can be recorded before it opens. Until then, the website shows it as upcoming.

```
$ make last-call

jcs, version 1.0
Draft number [02]:
draft-ts-jordan-jcs-02, released 2026-12-01

Opening a Working Group Last Call on draft 02.
Opens [2026-12-02]:
Closes (the last day comments are accepted) [2026-12-16]:

This will set the Working Group Last Call of draft 02 of version 1.0 in 03-Work-Items/jcs/registry.yaml to:

        last_call:
          opens: 2026-12-02
          closes: 2026-12-16

Write it (y/n) [y]:
```

**If the draft already has one**, it offers:

1. **Change its dates**, to postpone, shorten, or extend it
2. **Withdraw it**, to end it early, with the date it ended
3. **Record its outcome**, when it closes: a link starting with `https://`, such as the issue that summarizes the comments, or a short text, such as `No comments received.`

**If it was held before it was recorded**, give its real dates. When it ended before today, the command asks whether to record it as held earlier and added today, and the website then says so.

## How People Comment

The draft's page explains how. Comments come as an issue in the Working Group repository, using the **Work Item Comment** template, or, during a Public Review, as an email to [public-review@ostera.org](mailto:public-review@ostera.org).

## When It Ends

* **No changes:** record the outcome. The draft can go on to its next step, or be approved. See [Approval and Publication](approval-and-publication.md).
* **Changes:** record the outcome, and release a new draft with the changes. See [Release a Draft](release-draft.md). The new draft then gets its own Last Call, Public Review, or approval, as needed.
