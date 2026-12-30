---
name: python-env
description: >
  Detects the Python package/environment manager used in the current project and ensures all Python commands use it correctly.
  TRIGGER this skill whenever you need to: run a Python script, install/remove packages, run pytest/linters/formatters,
  execute any CLI tool from a Python environment, or any task that touches `python`, `pip`, or Python tooling.
  Even if the user just says "run this" or "install X" without mentioning Python explicitly — if the command involves Python, use this skill.
---

# Python Environment Detection

Before running any Python command in a project, you must detect which environment manager is in use and adapt your commands accordingly. Running bare `python`, `pip install`, or `pytest` without respecting the project's tooling leads to broken installs, missing dependencies, and confused users.

## Detection Order

Check these signals in order. Use the **first match** — projects sometimes have leftover config files from previous setups, so priority matters.

### 1. uv

**Signals:** `uv.lock` exists, or `pyproject.toml` contains `[tool.uv]`

**Commands:**
- Run Python: `uv run python script.py`
- Install package: `uv add <package>`
- Install dev dependency: `uv add --dev <package>`
- Install from lockfile: `uv sync`
- Run tool (pytest, ruff, etc.): `uv run pytest`, `uv run ruff check .`

### 2. Poetry

**Signals:** `poetry.lock` exists, or `pyproject.toml` contains `[tool.poetry]`

**Commands:**
- Run Python: `poetry run python script.py`
- Install package: `poetry add <package>`
- Install dev dependency: `poetry add --group dev <package>`
- Install from lockfile: `poetry install`
- Run tool: `poetry run pytest`, `poetry run ruff check .`

### 3. Pipenv

**Signals:** `Pipfile` exists

**Commands:**
- Run Python: `pipenv run python script.py`
- Install package: `pipenv install <package>`
- Install dev dependency: `pipenv install --dev <package>`
- Install from lockfile: `pipenv install`
- Run tool: `pipenv run pytest`

### 4. Conda / Mamba

**Signals:** `environment.yml` or `environment.yaml` exists

Check if `mamba` is available (prefer it over `conda` as it's faster):

**Commands (mamba if available, else conda):**
- Run Python: `conda run -n <env_name> python script.py` (read env name from `environment.yml` `name:` field)
- Install package: `conda install <package>` or `mamba install <package>`
- Install from file: `conda env update -f environment.yml`
- Run tool: `conda run -n <env_name> pytest`

### 5. pip + virtualenv

**Signals:** A virtual environment exists in the project. Detect by searching for `pyvenv.cfg` in common locations:

```bash
find . -maxdepth 3 -name "pyvenv.cfg" -not -path "*/node_modules/*" 2>/dev/null | head -1
```

The virtualenv root is the directory containing `pyvenv.cfg`. For example, if found at `./.venv/pyvenv.cfg`, the venv is `.venv/`.

**Commands:**
- Activate first, then run: `source <venv_path>/bin/activate && python script.py`
- Install package: `source <venv_path>/bin/activate && pip install <package>`
- Install from requirements: `source <venv_path>/bin/activate && pip install -r requirements.txt`
- Run tool: `source <venv_path>/bin/activate && pytest`

On Windows (if detected), use `<venv_path>\Scripts\activate` instead.

### 6. No manager detected

If none of the above signals are found, the project may not use a managed environment. In this case:
- Check if `pyproject.toml` or `setup.py`/`setup.cfg` exists — the project might just need an environment created. Ask the user which manager they'd like to use.
- If there's genuinely no Python project structure, it's fine to use bare `python` / `pip`.

## Important Behaviors

- **Always detect before running.** Don't assume. A quick file check takes a fraction of a second and prevents broken commands.
- **Respect the lockfile.** Never run `pip install` in a project that uses `uv`, `poetry`, or `pipenv` — it bypasses the lockfile and can corrupt the environment.
- **Don't mix managers.** If the project uses uv, don't also run poetry commands or source a venv manually — uv manages its own virtualenv internally.
- **Propagate to all Python commands.** This applies to everything: `python`, `pip`, `pytest`, `mypy`, `ruff`, `black`, `flask run`, `django-admin`, `celery`, `gunicorn` — any executable that lives inside the Python environment.
