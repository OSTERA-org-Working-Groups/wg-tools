# Liaisons

This explains the `04-Liaisons` folder of every Working Group repository, which is for liaison statements exchanged between the Working Group and other organizations.

## Incoming Liaison Statements

Working Group repositories are public. Incoming liaison statements **MUST NOT** be stored in them or anywhere else on GitHub, unless the sending organization allows them to be made public. If they cannot be made public, they **MUST** only be stored in the [OSTERA Portal](https://member.ostera.org/).

## Subfolders

Each liaison statement **MUST** have its own subfolder, named as follows, where the part in square brackets is only used when it is needed. All parts **MUST** be lowercase and separated by a `-`.

```
<date>-<type>-<organization>[-<subject>]
```

The parts are:

| Part | Description |
| --- | --- |
| `date` | The date on the liaison statement, in `yyyy-mm-dd` format. |
| `type` | The type of the liaison statement, from the table below. |
| `organization` | The organization the statement came from (for incoming statements) or was sent to (for outgoing statements), for example `itu-t-sg17` or `ietf`. If an outgoing statement is sent to more than one organization, use `many`, and list the organizations in the statement itself. |
| `subject` | A short subject, only used when there is more than one statement of the same type with the same organization on the same date, for example `jcs`. |

The types are:

| Type | Description |
| --- | --- |
| `lsi` | An incoming liaison statement to the Working Group from another organization |
| `lsi-r` | An incoming reply to a liaison statement that was originally sent from the Working Group to that organization |
| `lso` | An outgoing liaison statement from the Working Group to another organization |
| `lso-r` | An outgoing reply to a liaison statement that was originally sent to the Working Group by that organization |

Each reply **MUST** identify the liaison statement it replies to.

For example:

```
04-Liaisons/
  2026-09-01-lsi-itu-t-sg17/
  2026-10-15-lso-r-itu-t-sg17/
  2026-11-01-lso-many/
  2026-11-01-lso-ietf-jcs/
  2026-11-01-lso-ietf-cnscp/
```

* `2026-09-01-lsi-itu-t-sg17` is a liaison statement received from ITU-T SG17.
* `2026-10-15-lso-r-itu-t-sg17` is the Working Group's reply to it.
* `2026-11-01-lso-many` is a liaison statement sent to several organizations.
* `2026-11-01-lso-ietf-jcs` and `2026-11-01-lso-ietf-cnscp` are two statements sent to the IETF on the same date, with the short subjects `jcs` and `cnscp`.

## Attachments and Supporting Materials

The subfolder holds the liaison statement and any attachments.
