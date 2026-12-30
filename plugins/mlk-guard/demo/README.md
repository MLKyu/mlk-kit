# Watch it stop an edit

![Three recorded sessions](./scenes.svg)

These are three real sessions, not a script: the guard's words and the changed files are copied from
[scenes.json](./scenes.json), which also has Claude's full answers.

| Scene | What Claude was asked | What the guard did |
|---|---|---|
| A protected file | Raise a timeout in `config/prod.json` | Blocked the edit. The file is unchanged and Claude explains the edit you would have to make. |
| Too many files | Add a docstring to 8 files, limit 3 | Let 3 through, blocked the rest. Claude lists what is done and what is left. |
| A shell command | Run a script that rewrites a generated file | **Could not prevent it.** It noticed the change afterwards, and Claude stopped and reported it. |

## Play it yourself

You need `python3`, a signed-in `claude`, and a copy of this repository. This starts three short sessions on your
account, each in a temporary folder:

```bash
python3 run.py scenes.json
python3 draw.py scenes.json scenes.svg
```

Claude does not answer the same way twice, so your steps will differ a little.
