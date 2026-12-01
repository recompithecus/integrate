def row:
  "- [\(.repo)](https://github.com/\(.repo)): " +
  (if .stale then "**stale** (no report this scan); " else "" end) +
  (if .report == null then "no previous report"
   else "last rebuilt \(.report.rebuilt); " +
     (if (.merged | length) == 0 then "no upstream merges"
      else "merged " + (.merged | map("[PR #\(.url | split("/") | last)](\(.url))") | join(", ")) end) +
     (if (.report.left_out | length) == 0 then "; nothing left out"
      else "; left out: " + (.report.left_out | map("`\(. | gsub("`"; "'"))`") | join(", ")) end)
   end);

(reduce inputs as $r ({}; .[$r.fork] = $r)) as $reports |
($inventory[0] | map(. as $fork | $reports[.repo] as $r |
  $fork + {report: $r, stale: ($r.cycle != $cycle),
           merged: [($r.merged // [])[] | select(.at[0:19] >= $since[0:19])]})) as $rows |
"# Fork integration digest\n\n\($rows | length) forks · \([$rows[].merged[]] | length) upstream merges · \([$rows[].report.left_out[]?] | length) branches left out · \([$rows[] | select(.stale)] | length) stale.\n",
"Merged counts cover the last seven days. Stale means the fork did not report in this scan.\n",
($rows[] | row)
