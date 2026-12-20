# Agent instructions

This repository is **public**. Anything pushed can be read, copied and cached by anyone, and deleting it
later does not take that back.

## Check for secrets before every commit

Never commit API keys, tokens, passwords, private keys, OAuth credentials, `.env` files, auth files such
as `~/.pi/agent/auth.json`, session logs, or private hostnames and personal data.

Many files under `home/` are linked live into `$HOME`, so tools rewrite them on their own. Read the whole
diff, including changes you did not make.

1. Stage only the files you mean to commit, by name. No `git add -A` or `git add .`.
2. Read `git diff --staged`.
3. Scan the staged changes:

   ```sh
   GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
   GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=color.diff GIT_CONFIG_VALUE_0=never \
     nix run nixpkgs#gitleaks -- git --staged --redact --no-banner .
   ```

   The variables matter: with `color.diff=always` in the git config, gitleaks reads nothing and
   reports no leaks. A result of `scanned ~0 bytes` means nothing was checked.

`.githooks/pre-commit` runs the same scan on every commit. Make sure it is on with
`git config core.hooksPath .githooks`, and never skip it with `--no-verify`.

If you find a secret, or the scan cannot run, stop: do not commit or push, and tell the user. If a secret
was already pushed, tell the user right away so they can revoke it. Removing the commit is not enough.

## Ship your changes

Once your changes are made and checked, do all of this without asking:

1. Branch off an up-to-date `main`. Never commit to `main` directly.
2. Commit in small steps, one logical change per commit, running the check above for each.
3. Push and open a PR with `gh pr create --base main`, describing what changed, why, and how it was
   tested.
4. Merge it with `gh pr merge --merge --delete-branch`, then confirm local `main` is up to date.

Do not merge if a check fails, the PR has conflicts, a reviewer has asked for changes, or you could not
verify that the change works. Leave the PR open and say why. Never force-push `main`.
