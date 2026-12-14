# Onboarding (10 minutes)

1. Read `README.md`: the toolkit statement (GTK4 + Granite 7 on runtime 9.1; four GTK3 apps remain) and the AppCenter AI policy.
2. Read `skills/toolkit-targeting/SKILL.md`, then skim `skills/native-ness/SKILL.md`.
3. Look at one real app: `audits/terminal.md` (GTK4 with libadwaita) and `audits/camera.md` (GTK4 without it). Compare with `audits/files.md` to see what GTK3 code looks like so you can recognize and avoid it.
4. Try the tools on any checkout:
   ```
   scripts/probe-toolkit.sh <checkout>
   scripts/lint-app.sh <checkout>
   ```
   Fixture with known failures: `scripts/lint-app.sh scripts/fixtures/bad-app` (exits 1).
5. Build the scaffold: `scripts/new-app.sh io.github.you.hello "Hello" ~/dev/hello`, then follow `QUICKSTART.md`.
6. Use `SKILL.md` as the router for everything else. When you learn something that is wrong or missing here, fix the file and rerun `scripts/validate-spec.sh`.

Tooling used to verify this repo: valac, meson, appstreamcli, desktop-file-validate, flatpak-builder, shellcheck. Granite 7.9.0 was compiled from source for testing; you do not need that to read or lint.
