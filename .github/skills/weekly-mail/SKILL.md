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
6. **Read-only work sources.** Jira, GitLab, and GitHub are evidence sources.
   Do not create, edit, comment on, assign, or transition work items, or
   change repository state, while preparing the report.

## Step 1 - establish the week and reference

Use the **current local ISO calendar week and ISO week-year** for the subject
`weekly WW<n>Y<yy> Report`, matching Merav's title without `System & Validation`.
For example, ISO week 49 of 2026 is `weekly WW49Y26 Report`. Use the last two
digits of the ISO week-year, including around calendar-year boundaries.
Report the last seven days, with explicit start/end dates. Do not increment
a previous mail's WW number or retain legacy subject suffixes such as `- Booter`.

Find mail from **Merav Mazor** with subject pattern
`System & Validation weekly WW<n>Y<yy> Report`:

1. Look for the preceding ISO week's report.
2. If absent, use the report from **two ISO weeks ago** and flag its
   reporting week, sent date, and age in the preview and completion summary.
3. If both are missing, still compose from the other evidence, with a clear
   missing-reference note. Do not silently use an even older report.

Start in `Inbox/Weekly`. Resolve the reference sender by full name with
`search_contacts` and use the exact SMTP address it returns. If the sender
cannot be resolved unambiguously, flag the reference as unverified and
continue with the other evidence. Discover folders if the location has changed.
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

Use the current clone's `HOME_REPO` and `HOME_EC_ACCUREV_GIT_REPO` paths
as described in [checkout path settings](../../instructions/checkout-paths.md).
The script defaults to the firmware checkout in the clone containing it.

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
`get_message` for truncated relevant bodies. Also read the user's latest sent
weekly's current, unquoted content to identify their active subitems and
pending follow-ups, even when these are absent from Merav's reference.
An in-window weekly is dated self-reported evidence, not independent
verification. An older weekly supplies carry-forward context only, not proof
of current progress. Look for substantive decisions, reported results,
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
Keep exact titles/IIDs, canonical MR `web_url`, source branches, review
evidence, timestamps, and actual pipeline outcomes in the supporting evidence.
Do not replace historical
results with the MR's current pipeline status. Note current review/conflict/
pipeline blockers separately from what happened during the window.

**GitHub:**

Discover schemas first. In repositories covered by the week's evidence,
find the user's authored and review-related PRs across states, with
pagination. Apply the same timestamp and attribution rules as GitLab;
distinguish a review request from a completed review. Collect canonical PR
`html_url`, number, exact source branch (`head.ref`), review/merge events,
and relevant CI results. Keep GitHub and GitLab identities, repositories,
and request numbers distinct.

**Jira:**

Use the authenticated Atlassian MCP tools read-only on the user's verified
site (`nuvoton-il.atlassian.net`). Start with assigned work and explicit
issue keys/links in the week's evidence, then use targeted searches for
retained report topics that may match other issues. Paginate searches;
do not limit matches to open issues, the current assignee, or one project.
Read candidate summaries/descriptions when necessary to establish the
relationship, and retain each verified key, browse URL, and match evidence.
Do not bulk-read unrelated Jira history.

Match by an explicit issue reference or an unambiguous relationship to the
same specific behavior, defect, or deliverable. A shared word such as ROM
or I3C, a similar title, or assignment alone is not enough. Keep uncertain
matches out of the report and note material uncertainty in the coverage
summary. Jira assignment or an old/closed ticket is not evidence that work
happened this week and does not determine the activity's completion status.
Honor explicit user-confirmed relationships before keyword matching. For this
user, **basic tests of the new I3C API's integrity** belong to **I3C Recovery
Boot (BST-138)**; reverify the ticket each run. This does not imply a match for
every I3C task or establish test progress. Follow issue parents/links when they
help explain naming differences. If a broad search fails, retry with a known
project or explicit key and report any remaining gap.

**Teams (best effort):**

Use `check_new_messages(limit=25, mark_seen=False)`. The filedrop backend
contains captured incoming messages only, not a complete sent/history record.
An empty result is a coverage limitation, not proof no Teams work occurred.

Disclose missing tools, unavailable sources, or incomplete history. Continue
with available evidence rather than inventing work or silently claiming full
coverage. If Outlook itself is unavailable, report the operational failure:
never claim a draft was saved.

## Step 3 - reconcile SWQA progress

Start by considering **every baseline item and every active subitem from the
user's latest weekly**, then apply these rules within each topic:

| Item or topic | Treatment |
|---|---|
| Current evidence of work on an existing item | Update its outcome/progress under the same topic |
| New evidenced technical work | Add under the appropriate inherited heading; add a descriptive heading if needed |
| No work evidenced this week with adequate source coverage | Omit that topic and its descendants |
| Fully completed before this reporting period | Remove |
| Completed during this reporting period | Keep, with `- done` |
| Development done but execution/review still pending | Keep when worked on this week; state the remaining step, not overall completion |
| Pending child of a topic worked on this week, or explicitly confirmed by the user | Keep as an outstanding step; label any old percentage with its reporting date rather than claiming fresh progress |
| Unknown progress or missing source | Do not invent progress; disclose coverage gaps |

Prune empty headings. For example, omit an untouched STI subtree, not just
its heading. An item saying `done, need to run` or `done, will send to review`
is not fully complete. Such wording does not exempt an untouched topic from
the omission rule. Reconcile child activities before omitting a subtree: API
migration and API-integrity testing are distinct deliverables. Do not lose a
pending test item just because its parent was summarized as migration work.
Match these children to Jira before final pruning, not only after deciding
which topics to retain. Work marked done last month still stays out.

Infer matching and status without asking the user to fill routine gaps.
Use explicit counts for percentages: `25 / 30 tests` supports approximately
`83% done`; a commit count or vague "in progress" does not. Keep development
and execution progress distinct. Only revise a baseline percentage when fresh
evidence supports the change. Every retained outcome needs current evidence;
never report an unsupported old status as newly verified.

Git is an **evidence source**, not a reason to move technical outcomes out of
SWQA. Put technical changes/results in SWQA; put repository workflow events
in the separate GIT section. Merge duplicate evidence into one outcome.

For every retained topic/activity, attach **all verified matching Jira
tickets** in that item's body, immediately before its status suffix (or
after a neutral topic label). Use the issue keys as linked labels, for
example `[DEMO-10](<verified browse URL>), [DEMO-11](<verified browse URL>)`.
Deduplicate keys within an item. Put each link at the most specific matching
topic/activity rather than in a separate Jira section or repeating a parent
match on every child. Leave items without a verified match unlinked; never
invent a ticket or remove otherwise evidenced work because Jira is unavailable.
Disclose missing Jira access or incomplete search coverage.

## Step 4 - compose SWQA and GIT

Start with `Hi all,` and `Weekly - WW<n> (<start>-<end>)`. Add an absence line
only when evidenced. Add a short reference/coverage note when a fallback,
missing reference, or material source gap needs review.

Use two top-level filled-disc headings: **SWQA**, then **GIT**. SWQA follows
Merav's nested topic structure, including deeper headings as needed. Do not
use the old MonthReview layout, fixed work-area order, or two-level limit.
Use properly nested HTML `<ul>`/`<li>` lists, with hollow-circle sub-bullets.
If a section has no qualifying items, say `No updates`.

Under **GIT**, use separate **GitLab** and **GitHub** subheadings, with each
workflow entry nested under its own forge. Use `No updates` under a forge
with complete coverage and no qualifying events; say `Source unavailable`
when its evidence could not be collected.

Each GIT entry has this required order:

`<linked MR/PR label> <exact source branch> <workflow status> <colored suffix>`

For example: `[MR !123](<verified MR URL>) feature/rom-tests reviewed - done`.
Use `PR #<number>` for GitHub. Every MR/PR label, including an entry reporting
CI, is a real hyperlink to that request's canonical URL, not bare text.
Use the source branch, not the target/default branch. Preserve the full branch
name; normal Outlook wrapping is fine. Keep the remaining status concise,
such as `merged`, `reviewed`, `awaiting approval`, `conflicts`, or `CI passed`.
Multiple events for the same request may have separate lines; each repeats
the link and source branch. Commit-only entries use a linked short SHA and
the same branch/status order, with the branch verified from the evidence.

Retrieve missing URLs or branches from the source metadata before composing.
If a URL cannot be verified, omit that GIT entry and report the evidence gap
rather than printing an unlinked request number. If only the branch remains
unavailable, explicitly use `branch unavailable` in its slot and flag it for
review. Never guess a URL, branch, or successful result.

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
            o Fixed the ROM test setup. [DEMO-10](https://jira.example.test/browse/DEMO-10), [DEMO-11](https://jira.example.test/browse/DEMO-11) - done
        o I3C boot process
            o API development complete; execution pending. - still going
* GIT
    o GitLab
        o [MR !123](https://gitlab.example.test/team/rom/-/merge_requests/123) feature/rom-tests reviewed - done
        o [MR !124](https://gitlab.example.test/team/rom/-/merge_requests/124) fix/i3c-recovery CI failed - still going
    o GitHub
        o [PR #93](https://github.example.test/team/tools/pull/93) fix/test-setup review requested - done

<actual Outlook signature>
```

In this example, previously completed items and an untouched STI topic have
been removed; the pending API execution is not called fully done. A completed
review-request action does not claim the review itself is complete. All example
URLs, branches, and issue matches are illustrative, not evidence for a real mail.

## Step 5 - save a formatted draft

Search Sent Items for the user's own `weekly WW<n>Y<yy> Report` messages and
legacy `Weekly - WW...` messages to preserve the conversation **only**.
Prefer the latest matching sent weekly across both formats; widen a bounded
search if needed. Reusing an old thread never changes the new subject format.
Do not stop for an old date or a missing week. No match means a new mail, not
a missing-input error.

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
style="color:...">` around each status suffix. Render verified Jira keys and
MR/PR/commit labels as real `<a href="...">...</a>` elements; Markdown notation
is for the preview only. HTML-escape text, branch names, labels, and URL
attribute values. The Outlook reply path must retain the existing HTML
history, including styles, lists and links; never use escaped plain-text
readback as a replacement for formatted history. When Outlook's native reply
already supplies the correct signature, retain it rather than adding a second
one, and verify it through readback. Discover the tool schemas
before saving: new drafts need `html_body`; replies need `html_body` and
explicit `to`, `cc`, `bcc` overrides. If schemas are stale, report that the
Outlook MCP server must reload. Do not use direct COM or a plain-text fallback.

For an existing thread:

```text
reply_to_message(
    entry_id="<existing weekly id>", body="<full preview>",
    reply_all=True, send=False, subject="weekly WW<current>Y<yy> Report",
    html_body="<report and reply-signature fragment>",
    to="<resolved Ben address>; <resolved Ronen address>", cc="", bcc=""
)
```

With no existing thread:

```text
create_draft(
    to="<resolved Ben address>; <resolved Ronen address>",
    subject="weekly WW<current>Y<yy> Report", body="<full preview>", cc="", bcc="",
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

Also check that the new report has GitLab/GitHub grouping, each GIT entry's
source branch and status, and every expected Jira key at its matching topic.
Check the generated HTML's anchor targets against the verified source URLs
before saving. If saved HTML is exposed by readback, verify those anchors
there too; plain-text readback alone cannot prove clickable links survived.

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
