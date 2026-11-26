# Meetings

This explains the `02-Meetings` folder of every Working Group repository, which is for meeting documents, such as agendas, reports, and presentations, and how meetings are listed on the Working Group website.

## Subfolders

Each meeting **MUST** have its own subfolder, named with the date of the meeting in `yyyy-mm-dd` format, for example `2026-09-01`.

## Filenames

The agenda and the meeting report in each subfolder **MUST** be named `agenda.md` and `report.md`, because the website uses those names to build its links. Presentations and other materials can also be stored in the subfolder, but they are not linked from the website.

```
02-Meetings/
  2026-09-01/
    agenda.md
    report.md
    jcs-update.pdf
  2026-12-01/
    agenda.md
```

## Listing Meetings

To list a meeting on the Meetings page of the website, add it to `06-Website/_data/meetings.yml`, newest first. When the file has no meetings yet, it holds only `[]`; replace the `[]` with the first meeting.

```yaml
- date: 2026-12-01
  title: "Working Group Meeting"
  agenda: true
  report: false
- date: 2026-09-01
  title: "Working Group Meeting"
  agenda: true
  report: true
```

The fields are:

| Field | Required | Description |
| --- | --- | --- |
| `date` | Yes | The date of the meeting, in `yyyy-mm-dd` format. It **MUST** be the same as the name of the meeting's subfolder, because the links to the agenda and the report are built from it. |
| `title` | Yes | A short description of the meeting, shown in the Meeting column. Put it in double quotes. |
| `agenda` | No | `true` once `agenda.md` is in the meeting's subfolder. The Agenda column then links to it. |
| `report` | No | `true` once `report.md` is in the meeting's subfolder. The Report column then links to it. |

When the report of a meeting is added later, change its `report` to `true`.
