#!/usr/bin/env bash
# Run after ./rebuild.sh on a disposable Linux account or VM.
set -euo pipefail
[[ "$(uname -s)" == Linux ]]
# Home Manager's session script permits unset environment variables.
set +u
# shellcheck source=/dev/null
. "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
set -u
export PATH="$HOME/.nix-profile/bin:$PATH"
for tool in rg fd fzf jq lazygit nvim tmux uv node pi git zsh starship python3 claude codex; do
  command -v "$tool"
done
[[ "$(git config --global user.name)" == haglis ]]
[[ "$EDITOR" == nvim ]]
for target in .config/nvim .config/wezterm .config/herdr .claude/settings.json .claude/CLAUDE.md .codex/AGENTS.md .config/opencode/AGENTS.md; do
  [[ -L "$HOME/$target" && -e "$HOME/$target" ]]
done
zsh -lic '[[ "$EDITOR" == nvim ]] && [[ "${aliases[vim]}" == nvim ]] && [[ "${aliases[ls]}" == *"--color=auto"* ]]'
bash -lic '[[ "$EDITOR" == nvim ]] && command -v python3 && command -v starship'
python3 - <<'PY'
import json
import subprocess
import sys
import tempfile
from pathlib import Path

import datasets
import dill
import matplotlib
import numpy as np
import pytest
import tiktoken
import torch
import transformers

assert sys.version_info[:2] == (3, 14), sys.version
assert torch.equal(torch.arange(4) ** 2, torch.tensor([0, 1, 4, 9]))
assert np.array_equal(np.arange(4) ** 2, [0, 1, 4, 9])
assert dill.loads(dill.dumps(lambda x: x + 1))(2) == 3
mapped = datasets.Dataset.from_dict({"x": [1, 2]}).map(lambda row: {"x": row["x"] + 1})
assert mapped["x"] == [2, 3]
matplotlib.use("Agg")
import matplotlib.pyplot as plt
with tempfile.TemporaryDirectory() as directory:
    plt.plot([0, 1], [0, 1])
    plt.savefig(Path(directory) / "plot.png")
    assert (Path(directory) / "plot.png").stat().st_size > 0
# Every optional hook must be syntactically valid and harmless when its tool
# is missing. The test VM intentionally has none of the macOS helper tools.
settings = json.loads((Path.home() / ".claude/settings.json").read_text())
for entry in settings["hooks"]["SessionStart"]:
    for hook in entry["hooks"]:
        subprocess.run(["bash", "-n", "-c", hook["command"]], check=True)
        subprocess.run(["bash", "-c", hook["command"]], check=True)
print("Linux smoke tests passed:", sys.version.split()[0], "torch", torch.__version__)
PY
