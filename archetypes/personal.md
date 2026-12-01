---
title: "{{ replace .File.ContentBaseName "-" " " | title }}"
date: {{ .Date }}
draft: true
tags: []
summary: ""
---

**TL;DR:** <!-- 2-3 sentences: what this is and the interesting bit. -->

## Why

<!-- What problem or curiosity started it. -->

## How it works

<!-- The interesting part. At most one or two snippets. Reverse engineering:
describe the protocol, never publish keys, tokens, credentials, firmware
dumps or raw captures. -->

## What's next

<!-- Optional. Delete if there is nothing. -->

---

**How this was made**\
AI help: <!-- e.g. an AI agent driving Ghidra for decompiling, parsing captures.
Never name the tool. -->\
Code: reviewed line by line by me, like any other patch.
