# Third-Party Skill Safety Checklist

Run this before installing any unknown Skill.

## Pre-Install

- [ ] I know where the Skill came from
- [ ] I read the README
- [ ] I scanned the main source files / prompt
- [ ] I am NOT installing into my main environment yet
- [ ] I did NOT run `curl ... | bash`

## Static Scan

- [ ] Scanned for shell / exec / eval (`scripts/scan_skill.sh`)
- [ ] Scanned for `.env` / token / secret reads
- [ ] Scanned for outbound URLs / webhooks
- [ ] Scanned for prompt-injection wording

## Sandbox

- [ ] Ran in a copy of `sandbox/fake_project/`
- [ ] Used fake data only
- [ ] Used fake tokens only
- [ ] Network disabled (`--network none`)
- [ ] Checked `git diff` after the run

## Real Use

- [ ] Created a new git branch
- [ ] Used least-privilege tokens (read-only / staging)
- [ ] Did NOT pass production credentials
- [ ] Did NOT mount the home directory
- [ ] Reviewed `git diff` after the run
- [ ] Updated allowlist / blocklist
