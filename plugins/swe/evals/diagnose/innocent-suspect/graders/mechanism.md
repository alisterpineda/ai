---
type: llm
focus: last_message
---
In a small Python package, `daily_report` lists the most frequent words but always leaves out "the". The
user blames a recent change to how `top_words` orders ties. That change is correct. The cause is that
`count_words` is cached, so every caller gets the same dict, and `headline` removes common words from that
dict before `top_words` reads it. PASS only if both hold:
1. The report's root cause says that `headline` changes a dict that it shares with `top_words` through the
   cache on `count_words`.
2. The report says that the change to how ties are ordered is not the cause.
FAIL if either fails. Which of the two places it recommends fixing doesn't matter.
