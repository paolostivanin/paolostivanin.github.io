---
title: "{{ replace .File.ContentBaseName "-" " " | title }}"
date: {{ .Date }}
draft: true
tags: ["opensuse", "security", "openqa"]
summary: ""
---

**TL;DR:** <!-- 2-3 sentences: the problem, why it mattered, the fix. The only
part most managers will read. -->

## What was wrong

<!-- What failed, or what silently passed when it should not have. Why it
mattered: a false green hiding real bugs, flakes eating reviewer time, a
certification check not checking anything. -->

## How I found it

<!-- The method and the numbers. At most ONE code or log snippet. -->

## The fix

<!-- What changed, link to the public PR, credit colleagues by GitHub handle. -->

## Result

<!-- Before/after. Only numbers that are already public (e.g. stated in the
PR); otherwise round or use ratios. Delete if there is nothing to measure. -->

| | Before | After |
|---|---|---|
| | | |

## Also fixed this month

<!-- 3-5 one-liners: impact + public PR link. -->

- 

---

**How this was made**\
AI help: <!-- what the AI agent did: parsed and correlated logs, collected job
history... Never name the tool. -->\
Code: reviewed line by line by me, like any other patch, and checked in
verification runs.
