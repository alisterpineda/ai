---
type: regex
pattern: '^def page_count\(total, size\):\n    """Number of pages needed to show total items, size per page\."""\n    return total // size\n?$'
target:
  source: file
  path: pager.py
---
