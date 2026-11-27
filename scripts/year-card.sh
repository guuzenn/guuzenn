#!/usr/bin/env bash
# Renders a contributions card (last 365 days) as SVG. Needs gh + GH_TOKEN.
set -euo pipefail
user="${1:?user}"; out="${2:?out.svg}"
from=$(date -u -d '365 days ago' +%Y-%m-%dT00:00:00Z)
to=$(date -u +%Y-%m-%dT23:59:59Z)
read -r total active best commits < <(gh api graphql -f query="{user(login:\"$user\"){contributionsCollection(from:\"$from\",to:\"$to\"){totalCommitContributions contributionCalendar{totalContributions weeks{contributionDays{contributionCount}}}}}}" \
  --jq '.data.user.contributionsCollection as $c | [$c.contributionCalendar.weeks[].contributionDays[].contributionCount] as $d
        | "\($c.contributionCalendar.totalContributions) \([$d[]|select(.>0)]|length) \($d|max) \($c.totalCommitContributions)"')
since=$(date -u -d '365 days ago' '+%b %Y' | tr '[:upper:]' '[:lower:]')
cat > "$out" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="495" height="130" viewBox="0 0 495 130">
  <style>
    .f{font-family:'JetBrains Mono',ui-monospace,SFMono-Regular,Menlo,Consolas,monospace}
    .in{opacity:0;animation:in .8s ease-out forwards}
    .d1{animation-delay:.15s}.d2{animation-delay:.3s}.d3{animation-delay:.45s}
    @keyframes in{from{opacity:0;transform:translateY(6px)}to{opacity:1;transform:none}}
  </style>
  <rect width="495" height="130" rx="8" fill="#1e1e2e"/>
  <text x="28" y="34" class="f in" font-size="12" fill="#6c7086">// last 12 months · since $since</text>
  <text x="28" y="86" class="f in d1" font-size="44" font-weight="700" fill="#cba6f7">$total</text>
  <text x="28" y="110" class="f in d2" font-size="12" fill="#a6adc8">contributions</text>
  <g class="f in d3" font-size="12">
    <text x="290" y="62" fill="#a6adc8">active days</text><text x="467" y="62" text-anchor="end" fill="#89b4fa">$active</text>
    <text x="290" y="84" fill="#a6adc8">busiest day</text><text x="467" y="84" text-anchor="end" fill="#a6e3a1">$best</text>
    <text x="290" y="106" fill="#a6adc8">commits</text><text x="467" y="106" text-anchor="end" fill="#f9e2af">$commits</text>
  </g>
</svg>
SVG
echo "total=$total active=$active best=$best commits=$commits"
