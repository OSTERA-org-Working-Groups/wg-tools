# Approval and Publication

The document number, the approval, and the publication involve the OSTERA Secretariat, which keeps the official list of numbers and publishes approved documents at [pub.ostera.org](https://pub.ostera.org/).

## The Document Number

Every document that is published has a document number, such as `OSTERA TS 1000`. The Secretariat assigns it when the Working Group knows that the document is actually going to be released. If someone needs it earlier, for example for a grant or a regulator, the Secretariat can reserve it. A number is never reused, even if the work item is abandoned.

To get one, ask the Secretariat, giving the work item's short name, full name, type code, and Working Group. Its type code **MUST** match the work item's `type`. Then:

* **If you will release another draft,** put the number on its cover page and in its citation. `make add-draft` asks for the number while the work item has none.
* **If you will not,** put it after `number:` in the work item's `registry.yaml`, such as `number: "OSTERA TS 1000"`, and follow [Every Change](README.md#every-change). You do not need a new draft only to add the number. See [Small Edits](release-draft.md#small-edits).

If a work item is abandoned, tell the Secretariat, so it can retire its number.

## Approval

When a draft is approved for publication as a final deliverable, follow [Every Change](README.md#every-change), with `make approved` at step 6. It asks for the draft (suggesting the latest) and the date (suggesting today).

A decision to send a draft to a Working Group Last Call or a Public Review is **not** this approval, so do not record it with `make approved`. The approval can still come before them. For example, the same meeting can send a draft to both, and also approve it for publication if no comments come in. It then does not need another approval.

A new draft after the approval needs its own approval.

The date of the approval is also the publication date. It goes on the cover page of the published document, and in its citation, so make sure that it is right.

## Publication

1. Tell the Secretariat that the draft is approved. The Secretariat publishes it, once the version has had at least one Working Group Last Call of at least 14 days and at least one Public Review of at least 30 days, and the latest draft is approved.
2. The Secretariat prepares the final PDF from the approved draft, with its document number and publication date, and checks it. It may ask the authors or editors for a new PDF, or to fix something small. These [small edits](release-draft.md#small-edits) do not need a new draft, and the draft on the Working Group's website does not change. The Secretariat compares the final PDF with the approved draft, and reviews every change.
3. Once the Secretariat tells you that it is published, follow [Every Change](README.md#every-change), with `make published` at step 6. It asks for the publication date, and suggests the date of the approval. This is the date on the cover page, not the day the document appeared on the website, which may be much later.

The work item's drafts, Last Calls, and Public Reviews stay in the registry, so its pages keep their full history, and the published document's page at pub.ostera.org links back to them.

If the Secretariat has to take a publication back because of a serious mistake, it will ask you to undo step 3. In the work item's `registry.yaml`, delete the date after `published:`, and follow [Every Change](README.md#every-change).

To start the next version, see [Start a New Version](release-draft.md#start-a-new-version). It keeps the same document number.
