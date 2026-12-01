(reduce $reports[0][] as $r ({}; .[$r.fork] = $r)) as $by_repo |
$run[0] + {forks: ($inventory[0] | map(.repo as $repo | $by_repo[$repo] as $r |
  {repo: $repo} +
  (if $discovery == "success" and $r != null and $r.cycle == $cycle then
     {state: (if ($r.left_out|length) > 0 then "left-out" else "ready" end),
      status: ("Rebuilt " + $r.rebuilt[0:10] + " UTC · " +
        (if ($r.left_out|length) > 0 then "\($r.left_out|length) left out" else "Nothing left out" end))}
   elif $more != "" or $discovery != "success" then
     {state: "waiting", status: "No report in this batch"}
   else {state: "left-out", status: "No report in this scan"} end)))}
