# Offline event packs

In a Sandbox kingdom, open Settings and scroll to Sandbox event packs. Copy the example, edit it as plain JSON in an offline text editor, then copy the entire document and tap Import from clipboard. The replacement affects this kingdom only. Save to keep the pack. Resolve pending events before replacing or removing it.

```json
{"version":1,"events":[
  {"tone":"court","story":"A boatman needs a loan.",
   "choices":[
     {"label":"Lend six coins","effects":{"gold":-6,"happiness":3},"result":"The ferry runs again."},
     {"label":"Decline","effects":{},"result":"The boatman heads upriver."}
   ]}
]}
```

Use 1–24 unique stories in 32,768 characters or fewer. Narrators select by tone from calm, funny, court, hard and dark. Each story has up to 140 characters and two distinct choices. Labels allow 24 characters and results allow 120. Avoid markup, brackets and control characters.

Each choice accepts up to four integer effects from −30 to 30. Supported fields are gold, food, wood, stone, herbs, happiness, loyalty, health, legitimacy and bond. At least one choice must have no resource cost. Packs contain data only. Scripts and texture overrides are unsupported.

Saved games can also be copied from the royal archive. A backup is private game data in plain encoding. Keep it in a private offline note, clear the clipboard afterwards and restore only your own codes. The clipboard transport supports saves up to 300,000 bytes. The checksum detects accidental damage and does not authenticate the author.
