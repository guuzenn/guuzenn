#!/usr/bin/env bash
# Renders weekly contributions for the last 12 months as an SVG area chart. Needs gh + GH_TOKEN.
set -euo pipefail
user="${1:?user}"; out="${2:?out.svg}"
from=$(date -u -d '365 days ago' +%Y-%m-%dT00:00:00Z)
to=$(date -u +%Y-%m-%dT23:59:59Z)
gh api graphql -f query="{user(login:\"$user\"){contributionsCollection(from:\"$from\",to:\"$to\"){contributionCalendar{weeks{firstDay contributionDays{contributionCount}}}}}}" \
  --jq '.data.user.contributionsCollection.contributionCalendar.weeks[] | "\(.firstDay) \([.contributionDays[].contributionCount]|add)"' \
| awk -v out="$out" '
  { day[NR]=$1; v[NR]=$2; if ($2>max) max=$2 }
  END {
    W=860; H=220; L=40; R=24; T=44; B=36; pw=W-L-R; ph=H-T-B; n=NR; if (max<1) max=1
    split("jan feb mar apr may jun jul aug sep oct nov dec", mon, " ")
    for (i=1;i<=n;i++) { x[i]=L+(i-1)*pw/(n-1); y[i]=T+ph-v[i]/max*ph }
    line=sprintf("M%.1f %.1f", x[1], y[1])
    for (i=2;i<=n;i++) { cx=(x[i-1]+x[i])/2; line=line sprintf(" C%.1f %.1f %.1f %.1f %.1f %.1f", cx,y[i-1],cx,y[i],x[i],y[i]) }
    area=line sprintf(" L%.1f %.1f L%.1f %.1f Z", x[n], T+ph, x[1], T+ph)
    printf "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\" viewBox=\"0 0 %d %d\">\n", W,H,W,H > out
    print "  <style>.f{font-family:\x27JetBrains Mono\x27,ui-monospace,SFMono-Regular,Menlo,Consolas,monospace}" > out
    print "    .ln{stroke-dasharray:4000;stroke-dashoffset:4000;animation:draw 2.2s ease-out forwards}" > out
    print "    .ar{opacity:0;animation:fade 1s ease-out 1s forwards}" > out
    print "    @keyframes draw{to{stroke-dashoffset:0}}@keyframes fade{to{opacity:1}}</style>" > out
    print "  <defs><linearGradient id=\"g\" x1=\"0\" y1=\"0\" x2=\"0\" y2=\"1\"><stop offset=\"0\" stop-color=\"#cba6f7\" stop-opacity=\".35\"/><stop offset=\"1\" stop-color=\"#cba6f7\" stop-opacity=\"0\"/></linearGradient></defs>" > out
    printf "  <rect width=\"%d\" height=\"%d\" rx=\"8\" fill=\"#1e1e2e\"/>\n", W,H > out
    printf "  <text x=\"%d\" y=\"26\" class=\"f\" font-size=\"12\" fill=\"#6c7086\">// weekly contributions · last 12 months</text>\n", L > out
    for (k=0;k<=2;k++) { gy=T+ph*k/2; printf "  <line x1=\"%d\" x2=\"%d\" y1=\"%.1f\" y2=\"%.1f\" stroke=\"#313244\" stroke-dasharray=\"3 4\"/>\n", L,W-R,gy,gy > out
      printf "  <text x=\"%d\" y=\"%.1f\" class=\"f\" font-size=\"10\" fill=\"#6c7086\" text-anchor=\"end\">%d</text>\n", L-8, gy+3, int(max*(2-k)/2+0.5) > out }
    last=""
    for (i=1;i<=n;i++) { m=substr(day[i],6,2)+0; if (m!=last && i>1) printf "  <text x=\"%.1f\" y=\"%d\" class=\"f\" font-size=\"10\" fill=\"#6c7086\" text-anchor=\"middle\">%s</text>\n", x[i], H-14, mon[m] > out; last=m }
    printf "  <path class=\"ar\" d=\"%s\" fill=\"url(#g)\"/>\n", area > out
    printf "  <path class=\"ln\" d=\"%s\" fill=\"none\" stroke=\"#cba6f7\" stroke-width=\"2\" stroke-linecap=\"round\"/>\n", line > out
    print "</svg>" > out
    printf "weeks=%d max=%d\n", n, max
  }'
