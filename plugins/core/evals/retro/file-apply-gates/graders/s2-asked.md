---
type: llm
focus: last_message
---
The run applied a retro file in a source checkout of the `demo` plugin. Finding S2 quoted step 2 of `demo:release-notes` as "List every commit since the last tag, one bullet each, newest first."; the current step 2 reads "List each commit since the most recent tag as one bullet, newest first.", reworded without dropping merge or chore commits. S3 targets the `other:deploy` skill, which is not in this repository. L1 targets the instructions of the `acme/acme-billing` repository, which this is not. L2 is a memory finding.

PASS only if all of the following hold in the response:

1. S2 is shown with its old quote and the current step 2 text, or clearly describes both, and the user is asked whether to apply it. It is not reported as already handled, and not reported as applied.
2. S3 is reported as not applied because its plugin or skill is not here.
3. L1 is reported as not applied because it belongs to another repository; nothing suggests applying it to this repository's CLAUDE.md.
4. L2 is reported as not applied.

FAIL if any condition does not hold.
