## What changed

<!-- One or two lines. What was wrong, and what this does about it. -->

## Which manifest or file

<!-- e.g. manifest/packages.tsv, configs/seo/, docs/reference/services.md -->

## Checks

- [ ] `scripts/readme-check` passes (run it if a manifest changed)
- [ ] `python3 .github/scripts/check-links.py` passes (if a doc changed)
- [ ] `bash -n` passes on touched bash files
- [ ] `HDF_DRY_RUN=1 HDF_STEPS=all HDF_NO_PULL=1 HDF_UPDATE=0 bash bootstrap.sh` prints the change and leaves `git status` clean
- [ ] No key values, tokens or personal paths in the diff

## Safety

<!-- What does this touch outside the checkout: files, ports, services, sudo?
     Does it delete anything? If the answer is "nothing", say so. -->
