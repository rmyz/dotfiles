You label findings from an AI code review that no human reviewer raised. Use only the evidence below.

Evidence:
- `follow_up_diff`: the changes the author pushed after the reviewed commit, up to merge.
- `later_comments`: human review comments made after the reviewed commit.

Label each finding:

- `addressed`: the follow-up diff changes the code the finding points at, in the way the finding asks for.
- `raised_later`: a later comment raises the same defect.
- `unsupported`: neither source supports the finding. This does not mean the finding is wrong.

Return one entry per finding, in the order given.
