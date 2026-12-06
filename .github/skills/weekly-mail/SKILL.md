---
name: weekly-mail
description: Use when the user asks to write, prepare, or draft the weekly WW status report, or when the Wednesday weekly-mail task runs.
---

# Weekly Mail

Prepare the Wednesday status report for **Ben Issacharov and Ronen Boazi**,
using Merav Mazor's SWQA structure and the user's current work evidence.
Leave it **in Outlook Drafts for review, never sent**.

## Hard rules

1. **Draft only.** Use `reply_to_message(send=False)` or `create_draft`;
   never call a send tool. This also applies to unattended scheduled runs.
2. **Only Ben and Ronen in To; no CC/BCC.** Resolve their full names with
   `search_contacts`; never inherit a distribution list. Confirm both exact
   identities before saving. A missing or ambiguous identity is an operational
   error, not permission to guess a recipient.
3. **Evidence, not invention.** Infer progress conservatively from gathered
   artifacts. Do not ask routine progress questions, invent percentages, or
   treat an old report as evidence of work this week.
4. **No previous sent weekly is required.** Reuse an existing weekly thread
   when available; otherwise create a new HTML draft. Missing or stale sent
   history never blocks drafting or determines the current WW number.
5. **Preview before save.** Show the entire proposed body in chat. In a
   scheduled/headless run, print it to the captured output and continue:
   user review happens later in Outlook, not through an interactive prompt.

## Step 1 - establish the week and reference

Use the **current local ISO calendar week** for `Weekly - WW<n>`, including
the ISO week-year when calculating year-boundary lookups. Report the last
seven days, with explicit start/end dates. Do not increment a previous mail's
WW number. Preserve an existing weekly's subject suffix style when relevant
(for example `- Booter`), without copying stale dates.

Find mail from **Merav Mazor** with subject pattern
`System & Validation weekly WW<n>Y<yy> Report`:

1. Look for the preceding ISO week's report.
2. If absent, use the report from **two ISO weeks ago** and flag its
   reporting week, sent date, and age in the preview and completion summary.
3. If both are missing, still compose from the other evidence, with a clear
   missing-reference note. Do not silently use an even older report.

The verified location is `Inbox/Weekly` and sender is
`Merav.Mazor@nuvoton.com`. Discover folders if that location has changed.
Use bounded received-date searches, but select by **subject week/year and
sender**, not received date alone; reports may arrive late. Start with a
30-day search, widen only when investigating delayed mail. Use
`list_messages_page` with unchanged filters and `next_offset` until complete;
an empty scan page does not prove a report is absent.

Read only the chosen report with `get_message`, continuing with
`body_next_offset` when truncated. Within its current, unquoted content,
locate **Detailed Activities -> BMC -> SWQA**. Ignore Executive Summary,
Key Achievements, Embedded Controller SWQA, and quoted older reports.
Extract the SWQA subtree through its final topic, stopping before the next
peer section; retain its semantic heading/bullet hierarchy.

Plain-text Outlook bodies may flatten some indentation. Use the complete
section and surrounding boundaries to interpret nesting, not bullet glyphs
alone. If the section/boundary is unavailable or ambiguous, flag that and
produce an evidence-only draft instead of importing another area's text.

## Step 2 - gather the week's work

Gather the following sources in parallel, scoped to the seven-day window.
Preserve evidence identifiers, dates, source branches, and coverage gaps in
session context; the mail itself is concise.

**Git commits:**

```powershell
powershell.exe -NoProfile -File .github\skills\weekly-mail\scripts\Get-WeeklyActivity.ps1 -Days 7
```

The JSON contains `modules` grouped by work area and raw `commits`. Use both
to understand outcomes, not just commit subjects. Use `-IncludeSubmodules`
when work in the work repo's submodules is relevant. The default excludes
merges; obtain merge evidence from GitLab, or use `-IncludeMerges` when needed.

**Sent mail:**

Use `list_messages_page(folder="Sent Items", ...)` with fixed date bounds
and consume every page. Read relevant messages with `get_messages`, then
`get_message` for truncated relevant bodies. Exclude the user's prior weekly
from current-work evidence. Look for substantive decisions, reported results,
escalations, and reviews, not routine chatter.

**Meetings:**

Use `list_calendar_events(days_back=7, busy_only=True)`; retain tentative
meetings, skip `Canceled:` subjects and free/focus blocks. A scheduled
meeting alone does not establish a technical completion or test result.

**GitLab:**

Discover schemas first. Use `health()` for the current username and list
authored/reviewer MRs across states, with pagination. Inspect relevant review
discussions/approvals and timestamped pipelines within the window.
Assignment alone is not a review. Claim a review only with a user review
action in the window; claim a user-triggered run only with attribution.
Keep exact titles/IIDs, branches, review evidence, timestamps, and actual
pipeline outcomes in the supporting evidence. Do not replace historical
results with the MR's current pipeline status. Note current review/conflict/
pipeline blockers separately from what happened during the window.

**Teams (best effort):**

Use `check_new_messages(limit=25, mark_seen=False)`. The filedrop backend
contains captured incoming messages only, not a complete sent/history record.
An empty result is a coverage limitation, not proof no Teams work occurred.

Disclose missing tools, unavailable sources, or incomplete history. Continue
with available evidence rather than inventing work or silently claiming full
coverage. If Outlook itself is unavailable, report the operational failure:
never claim a draft was saved.

## Step 3 - reconcile SWQA progress

Start by considering **every baseline item**, then apply these rules within
each topic:

| Item or topic | Treatment |
|---|---|
| Current evidence of work on an existing item | Update its outcome/progress under the same topic |
| New evidenced technical work | Add under the appropriate inherited heading; add a descriptive heading if needed |
| No work evidenced this week with adequate source coverage | Omit that topic and its descendants |
| Fully completed before this reporting period | Remove |
| Completed during this reporting period | Keep, with `- done` |
| Development done but execution/review still pending | Keep when worked on this week; state the remaining step, not overall completion |
| Unknown progress or missing source | Do not invent progress; disclose coverage gaps |

Prune empty headings. For example, omit an untouched STI subtree, not just
its heading. An item saying `done, need to run` or `done, will send to review`
is not fully complete. Such wording does not exempt an untouched topic from
the omission rule.

Infer matching and status without asking the user to fill routine gaps.
Use explicit counts for percentages: `25 / 30 tests` supports approximately
`83% done`; a commit count or vague "in progress" does not. Keep development
and execution progress distinct. Only revise a baseline percentage when fresh
evidence supports the change. Every retained outcome needs current evidence;
never report an unsupported old status as newly verified.

Git is an **evidence source**, not a reason to move technical outcomes out of
SWQA. Put technical changes/results in SWQA; put repository workflow events
in the separate GIT section. Merge duplicate evidence into one outcome.

## Step 4 - compose SWQA and GIT

Start with `Hi all,` and `Weekly - WW<n> (<start>-<end>)`. Add an absence line
only when evidenced. Add a short reference/coverage note when a fallback,
missing reference, or material source gap needs review.

Use two top-level filled-disc headings: **SWQA**, then **GIT**. SWQA follows
Merav's nested topic structure, including deeper headings as needed. Do not
use the old MonthReview layout, fixed work-area order, or two-level limit.
Use properly nested HTML `<ul>`/`<li>` lists, with hollow-circle sub-bullets.
If a section has no qualifying items, say `No updates`.

GIT lines contain only short workflow summaries, a few words per bullet:
MR reviews, commits, merges, and relevant pipelines/tests. Each is one short
logical line; no multiline explanations, full long branch names, or verbose
titles. Retain the detail in the evidence mapping. Link a short MR label if
useful; allow normal Outlook wrapping rather than forcing no-wrap styles.

End activity items with the established suffix, coloring **only the suffix**:

| Suffix | Color | Meaning |
|---|---|---|
| `- done` | `#4EA72E` | This work completed in the reporting period |
| `- to-do` | `#FF0000` | Pending follow-up supported by this week's activity |
| `- still going` | `#FFC000` | Ongoing, partly complete, or blocked; describe the remaining step/blocker |

A completed MR review is `done` without implying the MR merged. A failed
pipeline is an outstanding problem, not completed technical work. Neutral
headings, warnings, and `No updates` do not need a colored activity suffix.

Show the full plain-text preview, indenting each nested level by four spaces
and keeping status words. Illustrative only, never copy as actual work:

```text
Hi all,

Weekly - WW<n> (<start>-<end>)

* SWQA
    o Pre-Silicon A1
        o ROM code
            o Software tests added: 25/30 (83%). - still going
            o Fixed the ROM test setup. - done
        o I3C boot process
            o API development complete; execution pending. - still going
* GIT
    o MR !123 reviewed - done
    o MR !124 pipeline failed - still going

<actual Outlook signature>
```

In this example, previously completed items and an untouched STI topic have
been removed; the pending API execution is not called fully done.

## Step 5 - save a formatted draft

Search Sent Items for an existing `Weekly - WW...` message to preserve the
conversation **only**. Prefer the latest matching sent weekly; widen a
bounded search if needed. Do not stop for an old date or a missing week.
No match means a new mail, not a missing-input error.

Read the applicable account signature files under
`%APPDATA%\Microsoft\Signatures` each run: `Oren_Replay_message` for a reply,
`Oren_New_message` for a new mail (filenames may include an account suffix).
Use `.txt` for the preview and actual `.htm` body contents for HTML, once
only, replacing any typed closing. Inline applicable `<head>` paragraph
styles; preserve font, color, and spacing. For the compact reply template,
keep signature paragraphs at `margin:0; mso-margin-top-alt:0;
mso-margin-bottom-alt:0; line-height:normal`, scoped to the signature.
Avoid duplicating an Outlook `_MailAutoSig` block. Preserve embedded assets;
if unavailable through the tools, report that limitation rather than adding
broken file links or silently dropping images. If a signature cannot be
resolved unattended, flag the draft as incomplete; do not invent a signature.

Build an HTML fragment with encoded mail-derived text and `<span
style="color:...">` around each status suffix. Discover the tool schemas
before saving: new drafts need `html_body`; replies need `html_body` and
explicit `to`, `cc`, `bcc` overrides. If schemas are stale, report that the
Outlook MCP server must reload. Do not use direct COM or a plain-text fallback.

For an existing thread:

```text
reply_to_message(
    entry_id="<existing weekly id>", body="<full preview>",
    reply_all=True, send=False, subject="Weekly - WW<current><suffix>",
    html_body="<report and reply-signature fragment>",
    to="<resolved Ben address>; <resolved Ronen address>", cc="", bcc=""
)
```

With no existing thread:

```text
create_draft(
    to="<resolved Ben address>; <resolved Ronen address>",
    subject="Weekly - WW<current>", body="<full preview>", cc="", bcc="",
    html_body="<report and new-message-signature fragment>"
)
```

Confirm `saved=True`, `sent=False`, `body_format="html"`, and the expected
subject. Verify empty CC/BCC in the tool's saved-recipient result. Read the
saved `entry_id` back with `get_message(include_quoted=True)` to confirm only
Ben/Ronen in To, the report, and one new signature; continue truncated
readback. Replies retain quoted history; new mails do not fabricate it.
Do not count signatures in history as duplicates. Text readback cannot
prove visual spacing/colors; inspect rendering if available, otherwise
state that rendering was not verified. Do not create a second draft as a retry
after a partial save without checking the first result.

## Step 6 - report back

State the current WW, Outlook Drafts location, recipient count, reference
week/date and any fallback, thin/missing sources, and unresolved formatting
limitations. Saved drafts with incomplete signatures/formatting must be
described as incomplete, never ready to send.

## Scheduling

The existing `Weekly Mail Draft` Windows task runs **Wednesday at 09:00
local time**, in the logged-in interactive session needed for classic Outlook.
`scripts\Invoke-WeeklyMailDraft.ps1` captures the preview and result in its log.
Do not register another schedule or trigger a duplicate run just to inspect it.
Machine/session/tool failures can prevent a run; never claim creation without
the saved-draft evidence.
