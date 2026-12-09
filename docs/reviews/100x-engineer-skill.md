# Review: DeadInternetStudios/100x-engineer-skill (v0.1.8)

Repo root: <clone>/100x-engineer-skill, `main` @ 56e6b1f (2026-12-09).
Paths below are relative to it. Line numbers are cited only where the file was
read with numbers; references are cited by file and section heading.

## 1. What it is

A one-thread "brief → reviewed, screenshot-proven prototype" pipeline for web
apps and small games, built from pstack (Cursor, MIT; pin in `UPSTREAM.md`).
One router skill (`skills/100x/SKILL.md`, 146 lines but ~16 KB: very long
lines) runs nine stages: Open (write the long prompt) → Core (riskiest slice,
scored) → Build → Depth (predicted next asks behind seams) → Polish ×3 →
Must-not-break → Review (second-model judge rounds) → Ship (preview only) →
Finish. Twelve mode skills sit beside it (`100x-judge`, `-grind`, `-solo`,
`-continue`, `-status`, `-overnight`, `-bakeoff`, …), 29 reference files
(~190 KB) and a ~100 k-line Node CLI (`bin/100x.mjs`, `lib/`) that does the
mechanical work and, above all, **refuses**: `100x finish`, `100x triage`,
`100x prompt check`, `100x verify status`.

The headline feature is "formal verification, one block at a time": a
dependency-free explicit-state checker (`skills/100x/assets/property-checker.mjs`)
that runs the project's real functions as transitions over a small model, six
property kinds, a git-tracked ledger (`verify/ledger.tsv`) whose rows go stale
when the covered code's hash changes, and a mutation tool that proves each
check can fail. The repo dogfoods it on its own CLI (`verify/ledger.tsv`,
`verify/red/*.txt`, `verify/mutation/*.txt`).

Maturity: very active (v0.1.8, PR #80, three weeks old), CI, fuzzing,
OpenSSF, 70+ test files. Much of the surface is marketing and multi-host
plumbing (19 i18n READMEs, banner PNGs per language, badges, 6 plugin
manifests, Cursor-SDK helper launcher). "Production-ready, formally verified"
in the tagline is stronger than its own docs, which are careful: a pass is
`exhaustive` *for the model and its bounds*, `bounded` or `sampled`; an
outside mutation test planted 92 defects and 7 survived
(`references/properties.md`, "Write the model so that a defect cannot hide").

License: MIT © 2026 Dead Internet Studios. Adapting wording is fine with a
credit line and the notice in `LICENSES/`.

## 2. Inventory

| Item | Path | Purpose | Relevance to us |
|---|---|---|---|
| router + pipeline | skills/100x/SKILL.md | stance, stages, "Always" rules | medium: stance lines, done-when per stage |
| judge | skills/100x-judge/SKILL.md | second-model review in rounds, triage rules, failure handling | **high** |
| grind | skills/100x-grind/SKILL.md | judge→fix→judge until a fresh judge says yes; stall rule | medium |
| solo | skills/100x-solo/SKILL.md, references/solo.md | self-review "from another chair" when no second model | **high** (rules transfer to any reviewer) |
| continue / status | skills/100x-continue, 100x-status | resume from STATE.md; six-line status | low: we have `Resume`, `backlog`, `handoff` |
| adhd | skills/100x-adhd | one question per turn, "Parked:" tangents | low: you prefer batched numbered questions |
| bakeoff + protocol | skills/100x-bakeoff, evals/PROTOCOL.md | blind A/B of skill-on vs skill-off, sign test, sealed key | medium: method, not tooling |
| routing eval | evals/triggers.json, lib/eval/routing.mjs | prompts → expected skill, near-misses, distractors, tune vs holdout | **high**, cheap to copy |
| properties | references/properties.md, assets/property-checker.mjs | six-property procedure, ledger, mutation | **high** for PLC state machines (procedure, not the JS checker) |
| must-not-break | references/must-not-break.md | one thing tested hard, after showing the check can fail | **high** |
| prompt | references/prompt.md | brief → long prompt; Riskiest unknown; proof asks | medium-high for `to-spec` |
| finish | references/finish.md | the refusal list; facts sized for a phone; "Look first" | **high** |
| decisions log | references/decisions.md | `phase decision why evidence result`, measured/inferred/guess | medium-high |
| rules / unattended | references/rules.md, unattended.md | owner-rule conflicts (minor/major, here/away); decide-infer-log | medium-high for AFK runs |
| principles | references/principles.md | 15 working principles (from pstack) | medium: #6, #12 |
| core / depth / polish / looks | references/core.md, depth.md, polish.md, looks.md | score the slice, predict next asks, visual worlds | low-medium (prototypes only) |
| prove-it | standalone/prove-it/SKILL.md | 114-line "before you say done" skill | medium: overlaps your reviewer, but useful in `implement` |
| skill lint / validate | scripts/skill-lint.mjs, lib/validate.mjs | names, links, one-hop references, every command and flag named exists, prose slop gate | medium |
| CLI, watchdog, gallery, shots, i18n, badges, plugin manifests | lib/, scripts/, docs/img, i18n/ | mechanics and marketing | none |

## 3. Core mechanisms

1. **Refusal gates in code, not prose.** `references/principles.md` #12:
   "When a correction repeats, make a tool refuse it instead of writing it
   again." `100x finish` (references/finish.md, list at the top) refuses: an
   ask closed without evidence that names a commit, file, backticked command
   or number; a must-not-break pass with no red run; a reviewed run with a
   finding that has no triage line; UNREVIEWED with no logged attempt to
   start the judge; a stale/broken/never-failed property. `100x triage`
   refuses reasons like `ok` (skills/100x-judge/SKILL.md:22).
2. **Show the check can fail.** references/must-not-break.md, Step 3: "A check
   that has never failed proves nothing. Put in one real defect … on a
   throwaway copy … watch the check fail with a message that names the
   defect." For properties, `100x verify mutate` plants single-edit defects in
   a copy and reports killed/survived; every survivor is read.
3. **Six properties per block.** references/properties.md: State,
   Transitions, Preconditions, Postconditions, Invariants, Liveness, each "as
   something that can be false". Blocks get their own rows; seams are checked
   as "A's guarantee meets B's precondition"; a system model calls the real
   functions of several blocks; assumptions (concurrency, clock, network) are
   stated.
4. **Why defects survived, and the fixes.** Same file, six steps: list the
   values you try (zero, negative, fraction, past each limit); one
   postcondition per field a step changes; say how a refusal fails (`throw`
   vs `unchanged`, so a silent no-op cannot pass as a refusal); keep a few
   whole-result tests; read the evidence files; read every survivor.
5. **Evidence levels.** `exhaustive | bounded | sampled`, "Never write
   'verified' for a sampled or bounded check." Decision rows start
   `measured.`, `inferred.` or `guess.` (references/decisions.md).
6. **Judge rounds with carried findings.** skills/100x-judge/SKILL.md:5-28: a
   fresh judge per round sees only the brief and the earlier findings with
   the builder's answers; lens moves code → UI/UX → ship test; the next judge
   checks the fixes. Triage rules :29-35: reject only with your own evidence;
   "If you reject more than half, read them again … the common mistake is
   defending your own work"; a blocker cannot be deferred; a finding without
   a severity word counts as a blocker.
7. **Failed reviewer handling.** skills/100x-judge/SKILL.md:36-41: retry once
   with a fallback; a self-look is labelled self-review, never "reviewed";
   "findings.md is missing but the child's summary lists findings. Treat the
   review as failed … the file is the evidence."
8. **Solo challenge rules** (references/solo.md, "The rules of a challenge"):
   commit first; change chairs (a named seat per look, never the same seat
   twice in a row); read only what a stranger reads, not your own STATE or
   commit messages; write suspicions before running anything, each ending
   in `Proof:` and `Result:`; findings before fixes; "A clean look is
   suspect: write what each probe would have shown if the work were broken,
   then look again from another seat"; "Before 'Ready to ship: yes', try to
   finish 'I would not ship this because…'".
9. **Grind stall rule.** skills/100x-grind/SKILL.md:21-28: a finding that comes
   back means the fix missed the cause — reproduce the judge's evidence first,
   never the same fix twice; stop after three ship tests in a row that bring
   nothing better, or at 15 rounds; "never ask a judge for a yes".
10. **Owner rules vs skill defaults.** references/rules.md: minor difference →
    follow silently, note it; major (a rule forbids what the run needs) →
    one question when the owner is here; when away, the stricter reading, the
    nearest way that keeps the rule, a `guess` row, and the conflict in the
    report's first lines. "Never weaken a rule to make the run easier."
11. **Decide, infer, log (owner away).** skills/100x/SKILL.md:20 and
    references/unattended.md: cheapest reversible choice, log it, keep going;
    a real blocker is built around and becomes the final message's first line.
12. **The long prompt.** references/prompt.md: Goal with two instances that
    count and two that do not for every ambiguous word; Rules as "X, not Y"
    with where each stops; **Riskiest unknown** with the 2-3 questions the
    first slice answers; asks each closed by a runnable observation; **proof
    asks** (planted case, clean control, real input, honest limit, blind A/B);
    Judge focus (2-6 questions a judge answers by running the thing).
13. **Summary from files, failures first.** README §3 and lib/look-first.mjs:
    the final message is printed by code from saved evidence; a `Look first.`
    line (failed check, no judge, judge said no, judge gave no answer) comes
    right after the verdict, before any good news.
14. **Routing eval.** evals/triggers.json: prompts with the one skill that
    should load (or null), `near` for look-alikes ("100x a status page for my
    shop" must not route to `100x-status`), 8 fake distractor skills, `tune`
    set (written by the builder, used to fix descriptions) vs `holdout` set
    (written by a model that never saw the descriptions, scored once).
15. **Honest self-evaluation.** evals/PROTOCOL.md: blind pairs judged in both
    orders, planted and identical controls, key sealed before verdicts, "ahead"
    only with ≥6 decisive pairs and p<0.05. Its own run was downgraded from
    "ahead" (12–2) to "not shown" (7–2, p=0.18) after label leakage was found
    (Amendments section).

## 4. Strong and weak points

Strong (ranked for this repo):
1. The **refusal** idea (#1): the rules you care most about are checked by a
   script at the moment of closing, not trusted to the agent.
2. **Red before green** applied everywhere (#2, #4): not just to unit tests but
   to every check that backs a claim, including the repo's own tests
   (`verify/red/`). The six survivor lessons are the best test-review
   heuristics I have seen in any of the six repos.
3. **Six properties** (#3) map one-to-one onto PLC step chains and FBs: step
   number = state, step conditions = transitions/preconditions, outputs and
   alarms = postconditions, interlocks = invariants, "the sequence always
   reaches Done or Fault" = liveness with its assumptions.
4. Reviewer **anti-self-defence rules** (#6, #8): ">half rejected → reread",
   "clean look is suspect", "finish the sentence 'I would not ship because…'".
5. **Routing eval with near-misses** (#14): cheap, and catches a real
   collision in this repo (see §5).
6. Owner-rules and away-mode policy (#10, #11): fills a gap in multi-implement.
7. Intellectual honesty of the eval protocol (#15) and of `solo.md` "The
   honest limit".

Weak / not for us:
- Scale of machinery: ~100 k lines of Node to enforce ~300 KB of prose. The
  enforcement idea transfers; the CLI does not (web-prototype-specific,
  Cursor-SDK-centric, Node 22, PowerShell is your shell).
- The checker runs JS functions. Your critical logic is Structured Text;
  the procedure transfers, the tool does not (TcUnit/xSTunit carries it).
- "Founder effort: over-build", "Options by default: build both behind a
  switch", Depth stage (build predicted next asks) all contradict your
  tickets' "bar restates, never extends" and the ponytail scope rule. Keep
  them out of builder prompts.
- One-thread, one-judge design: no parallel builders, no per-ticket bar, no
  tracker. Your multi-implement is ahead on orchestration.
- Very long prose. Main SKILL.md ≈ 16 KB in 146 lines; the whole skill set is
  110 KB of SKILL.md + 190 KB of references vs your 59 KB total. Your 250-line
  guard would not catch their kind of bloat; a byte guard would.
- Marketing claims ("production-ready", "formally verified") outrun the
  model-and-bounds caveats; treat its headline numbers as self-reported.

## 5. Compared with patrick-skills

Already as good or better here: fresh-context reviewer with `omitClaudeMd`,
per-criterion PASS/FAIL/UNVERIFIED, "No case, no finding", failed reviewer ≠
zero findings, contest needs evidence, run state file + Resume, handoff,
batched up-front questions, AFK verdict, branch gate, tracker landing.

Gaps this repo shows, each tied to a file:

| # | Gap | Where | Evidence |
|---|---|---|---|
| G1 | No one checks the builder's fixes after the one exchange; `code-review`'s ledger (which reopens fixed findings) is never fed per-ticket findings | multi-implement §4.3, §5.3; code-review §1 | multi-implement:100-108, code-review "review ledger" paragraph |
| G2 | New tests are never shown red; neither builder report nor reviewer asks for it | agents/ticket-builder.md "Build and verify", "Report"; agents/ticket-reviewer.md | builder report has `checks run`, no `red` line |
| G3 | Test review has no concrete heuristics for weak tests (untried boundary values, unnamed changed fields, silent no-op as refusal) | agents/ticket-reviewer.md "What to report" §3 | "Should — risky logic without a test" is the only test rule |
| G4 | Specs state behaviour as stories/"shall" lines but not as falsifiable state-machine properties | skills/to-spec/SKILL.md template "Behaviour" | — |
| G5 | Owner away + builder `blocked` on a design question → run stalls until the user returns | multi-implement:111-112 | "ask the user (batch …), then continue" |
| G6 | Evidence format is a convention, not checked; nothing refuses `criteria: met: looks fine` | builder report, multi-implement §5.6, backlog §2 | — |
| G7 | Report lists outcomes per ticket but no failures-first line | multi-implement §6 | — |
| G8 | Descriptions never tested for routing; one real collision: both `decide` and `team-comms` claim "had the meeting" | skills/decide/SKILL.md:3, skills/team-comms/SKILL.md:3 | grep "had the meeting" |
| G9 | Seven named dependencies live outside this repo and are not declared or checked: `tdd`, `grilling`, `glossary`, `framework-conventions`, `review-function-block`, `triage`, `pptx` | implement, ticket-builder, decide, code-review, ticket-reviewer, repo-setup, team-comms | `check-skills.ps1` checks frontmatter, line count, contracts only |
| G10 | Reviewers may return `No findings` after one pass; nothing makes a clean result earn itself | ticket-reviewer last paragraph, code-review §4 brief | — |
| G11 | `to-spec` has no "riskiest unknown", so to-tickets orders by dependency only, never by risk | to-spec template, to-tickets §2 | session-patterns: prototype "first versions too busy" |

## 6. Harvestable pieces

1. principles.md #12: "When a correction repeats, make a tool refuse it instead of writing it again."
2. must-not-break.md Step 3: "A check that has never failed proves nothing. Put in one real defect … Watch the check fail with a message that names the defect. Then undo it. Do this on a throwaway copy."
3. properties.md, the six questions table and "Write each as something that can be false. 'Money is handled correctly' is not a property. 'Refunded never exceeds paid, and paid never exceeds the total' is."
4. properties.md, defect-hiding steps 1-3: values to try (zero, negative, fraction, past each limit); one postcondition per changed field; say whether a refusal throws or leaves the state unchanged.
5. properties.md "What a pass means": exhaustive / bounded / sampled; "Never write 'verified' for a sampled or bounded check."
6. 100x-judge:31-35: "Reject only with your own evidence … 'I disagree' is not evidence." "If you reject more than half, read them again. Two models share priors, and the common mistake is defending your own work." "A blocker cannot be deferred."
7. 100x-judge:41: "findings.md is missing but the child's summary lists findings. Treat the review as failed … the file is the evidence."
8. 100x-grind:22: "A finding that comes back means your fix missed the cause. Reproduce the judge's evidence before you edit, and try a different fix, never the same one again."
9. solo.md rules 4, 8, 9: suspicions before running anything; "A clean look is suspect. When nothing broke, write what each probe would have shown if the work were broken"; "try to finish the sentence 'I would not ship this because…'".
10. rules.md: minor vs major rule conflicts; owner away → stricter reading + logged `guess`; "Never weaken a rule to make the run easier."
11. unattended.md "Decide without asking" + decisions.md row format `decision | why | evidence (measured./inferred./guess.) | result`, with the weak/strong examples.
12. prompt.md Goal rule: "For each word that could mean two things, give two instances that count and two that do not." Riskiest unknown: "One sentence, then the two or three questions the first try answers, and what changes when an answer is no."
13. prompt.md proof-ask shapes: planted case, clean control, real input, honest limit, blind A/B. "A claim of measurement usually needs a planted case, a clean control and real input together."
14. lib/look-first.mjs: failures before good news, fixed order.
15. evals/triggers.json shape: `{text, expect, near}` with tune/holdout sets and distractor skills.
16. standalone/prove-it "Common mistakes": old green, the test that cannot fail, screenshot taken not looked at, happy path only, effort as evidence, scope creep in words.
17. lib/validate.mjs idea: every named skill/command exists, every link resolves, every bundled file one hop from SKILL.md.

## 7. Fit with this repo (proposed edits, none applied)

Ordered by value per line added.

1. **agents/ticket-reviewer.md** (G2, G3, G10), ~8 lines:
   - Run each new or changed test against the fixed point as well (checkout
     the base sha in a scratch worktree). A test written for a criterion that
     passes on the base proves nothing for that criterion → Should.
   - Weak-test checks with a case: a boundary the code guards (0, negative,
     fraction, max, past max) that no test tries; a field a step changes that
     no assertion names; a refusal whose test passes when the code silently
     does nothing.
   - Before `No findings`: per criterion, one line on what a broken version
     would have shown and the run that shows it does not; and finish "I would
     not land this because…" — if it completes with something reproducible, it
     is a finding.
2. **agents/ticket-builder.md** (G2, harvest #6, #8), ~5 lines:
   - Report line `red: <test> — failed on <base sha>: <one-line output>` per
     criterion test (tdd already implies it; make it evidence).
   - Contest: "contesting more than half the findings → re-read them; the common
     mistake is defending your own work."
   - A finding the reviewer or branch gate raises again: reproduce its evidence
     first; never the same fix twice.
3. **skills/multi-implement/SKILL.md** (G1, G5, G7), ~10 lines:
   - §4.3: append each ticket's findings and the builder's sort to
     `.local/reviews/<run branch>.md`, so the branch gate's existing ledger
     logic re-checks "fixed" claims and reopens what came back. No new round.
   - New "Owner away" rule: a builder `blocked` on a **reversible** choice →
     take the cheapest reversible reading, record `decision | why | guess` in
     `run.md`, continue; irreversible or safety-relevant → park the ticket
     `blocked`, keep the other waves going. Every `guess` goes on the report's
     Look-first line.
   - §6: first line `Look first:` — not reviewed, landed-with-issue, unproven on
     <env>, escalations, guesses — before the per-ticket lines.
4. **skills/to-spec/SKILL.md** (G4, G11), template additions:
   - `## Riskiest unknown` — one sentence + 2-3 questions the first ticket
     answers + what changes if the answer is no.
   - `## Properties` (modules with logic: FBs, state machines, protocols) — one
     falsifiable line each for state, transitions, preconditions,
     postconditions, invariants (interlocks!), liveness with its assumptions;
     `none: <reason>` allowed.
   - Goal rule: an ambiguous word in the goal gets two instances that count
     and two that do not.
   - to-tickets §2: the riskiest-unknown slice is the first tracer bullet
     after prefactoring; each property becomes a criterion "proven by
     <TcUnit test>, shown red on a planted defect".
5. **agents/spec-checker.md** (G4): check 4 gains "a module with logic and no
   falsifiable property for its interlocks or its end states is a Major".
6. **scripts/check-skills.ps1** (G9, harvest #17), ~20 lines:
   - Every backticked skill/agent name in skills/ and agents/ resolves to this
     repo or to a new `skills/EXTERNAL.txt` (the seven names above, with their
     source). Every `references/…` link exists.
   - A byte limit per SKILL.md (e.g. 12 KB) beside the 250-line limit.
7. **tests/triggers.txt** + a one-off subagent run (G8): ~25 prompts
   `prompt|expected skill|near`, including "had the meeting, here are my notes"
   (team-comms recap) vs "had the meeting, record what we decided" (decide
   record). Fix the collision in the descriptions first: team-comms keeps
   recaps, decide keeps "record the decision".
8. **scripts/check-run.ps1** (G6, harvest #1), optional, ~40 lines: refuses a
   `run.md` with a `landed` ticket whose review column is empty, or a criteria
   line whose evidence names no sha, path, backticked command or number. Run it
   in multi-implement §5 before the report. Only worth it once G1-G3 are in.
9. **tests/contracts.txt**: pin the new phrases ("passes on the base",
   "A clean result", "Look first", "Riskiest unknown").

Do not port: the CLI, the JS property checker, watchdog/overnight/fill
clocks, polish passes, looks, morning gallery, Depth/"over-build"/"options by
default", the ADHD one-question style, Cursor-SDK helper rules, i18n and
badges. The bake-off is worth knowing as a method; for this repo the
equivalent is re-running `scripts/digest-sessions.py` after a month and
comparing friction counts per category.

## 8. Applied (2026-12-09)

Items 1-7 and 9 of section 7 are in; item 8 (`check-run.ps1`) is not. G9 is
closed by vendoring `tdd`, `grilling`, `triage`, `domain-modeling` and
`codebase-design` from mattpocock/skills @ 1fffdf0 (`skills/VENDORED.txt`) and
listing the rest in `skills/EXTERNAL.txt`. `check-skills.ps1` fails on an
undeclared skill and on a dead link (shown red on a planted copy).
`check-routing.ps1` routed 24 of 24 prompts correctly on haiku. The original
`decide` / `team-comms` descriptions also scored 24 of 24, so the "had the
meeting" overlap was a wording risk, not a measured misroute; the descriptions
were separated anyway.
