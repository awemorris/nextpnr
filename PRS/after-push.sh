#!/bin/bash
# Run after push-review.sh: #261's new title/description and review request, the join-rule
# reply on #252, then the Sourcery replies.
set -e
P=/home/jonathan/riscv/build/nextpnr-split/PRS
R=repos/openXC7/nextpnr
gh api -X PATCH $R/pulls/261 -f title="router2: the join rule (a critical arc joins its net only within a delay budget), on by default for xilinx with an overuse safeguard" -F body=@$P/pr261-body.md -q '"#261 updated"'
gh api -X POST $R/pulls/261/requested_reviewers -f 'reviewers[]=cavearr' -q '"review requested"' || echo "review request refused (not a collaborator?)"
gh api -X POST $R/issues/252/comments -F body=@$P/reply-join-rule.md -q .html_url
$P/post-replies.sh
