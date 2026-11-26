# Approval and Publication

The document number, the approval, and the publication involve the OSTERA Secretariat, which keeps the official list of numbers and publishes approved documents at [pub.ostera.org](https://pub.ostera.org/).

## The Document Number

Every work item gets a document number, such as `OSTERA TS 1000`. The Secretariat assigns it when the document is published. If the Working Group needs it earlier, for example for the cover page of a draft, the Secretariat can reserve it at any time. A number is never reused, even if the work item is abandoned.

To get one, ask the Secretariat, giving the work item's short name, full name, type code, and Working Group. Put it on the cover page of the next draft. `make add-draft` asks for it while the work item has none. Its type code **MUST** match the work item's `type`.

If a work item is abandoned, tell the Secretariat, so it can retire its number.

## Approval

When the Working Group approves a draft as a final deliverable, follow [Every Change](README.md#every-change), with `make approved` at step 6. It asks for the draft (suggesting the latest) and the date (suggesting today).

The approval can come before or after the draft's Working Group Last Call and Public Review. Approving a draft before them, at the same meeting that sends it to them, means it can be published without another approval if no comments come in. A new draft after the approval needs its own approval.

The date of the approval is also the date in the published document.

## Publication

1. Tell the Secretariat that the draft is approved. The Secretariat publishes it, once the version has had at least one Working Group Last Call of at least 14 days and at least one Public Review of at least 30 days, and the latest draft is approved.
2. Once it is published, follow [Every Change](README.md#every-change), with `make published` at step 6. It asks for the date it was published (suggesting today).

The work item's drafts, Last Calls, and Public Reviews stay in the registry, so its pages keep their full history, and the published document's page at pub.ostera.org links back to them.

To start the next version, see [Start a New Version](release-draft.md#start-a-new-version). It keeps the same document number.
