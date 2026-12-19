#!/bin/bash
# Posts the Sourcery reply drafts as threaded replies. Run only after push-review.sh.
D=/home/claude-1000/claude-1000/-home-jonathan-riscv/f3eccdd3-398b-4d4a-a4d7-1efe559e32f6/scratchpad/sourcery/replies
for f in $D/*.tsv; do n=$(basename $f .tsv)
  while IFS=$'\t' read -r id body; do
    [ -z "$id" ] && continue
    gh api -X POST repos/openXC7/nextpnr/pulls/$n/comments/$id/replies -f body="$body" -q '"\(.id)"' >/dev/null \
      && echo "#$n $id ok" || echo "#$n $id FAILED"
  done < $f
done
