# Python environments

The Python input follows the system's `nixpkgs` input, so both use the exact
same revision of the stable `nixpkgs-26.05-darwin` channel from `flake.lock`.
Linux uses Python from the separately pinned stable `nixos-26.05` input.

## Python 3.15

From this repository, enter the isolated Python 3.15 environment:

```sh
nix develop .#python315
python3 --version
python3 -c 'import numpy, pytest; print(numpy.__version__, pytest.__version__)'
```

Or run a command without entering an interactive shell:

```sh
nix develop .#python315 --command python3 --version
```

Build the interpreter and its packages without activating a system configuration:

```sh
nix build .#python315
./result/bin/python3 --version
```

This environment includes NumPy and pytest, built for the same Python 3.15
interpreter. Add further libraries to its `withPackages` list in `flake.nix`
and rebuild to verify their dependency closures. Do not mix Python 3.14 package
derivations into this environment. Nix manages this environment's site-packages;
use a project virtual environment for packages installed outside Nix.

## Existing ML environment

Home Manager continues to install Python 3.14 with pip, PyTorch, Matplotlib,
NumPy, Transformers, Datasets, tiktoken, and pytest.

Building that complete list with Python 3.15.2 previously failed using unstable
`nixpkgs-python` revision `2074cc672349f14240fb7ea90d509e0b643e9dd4`.
The observed failures included:

- `exceptiongroup` 1.3.1: its test expects older AttributeError suggestion wording.
- `dill` 0.4.1: function serialization accesses `code.co_lnotab`, removed in
  Python 3.15. Datasets depends on dill through its serialization and
  multiprocessing stack. Disabling tests does not repair that runtime issue.

The separate environment allows Python 3.15 use without making a Darwin rebuild
depend on this incompatible ML package closure. Retry the complete package list
after updating the shared input with `nix flake update nixpkgs`; verify
builds and runtime behavior before changing the Home Manager interpreter.
