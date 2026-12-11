---
name: Patch R Core
about: Checklist for the quarterly patch of the base R translations from Weblate to R Core
title: "Patch R Core - MONTH/YEAR"
labels: Patch
---

Create a patch for R Core.
The last patch was in {{DATE}}: {{LINK-TO-THE-PREVIOUS-ISSUE}}
Docs: https://contributor.r-project.org/translations/Weblate-server.html#quarterly-patch-for-r-core


### Prepare for the patch
- [ ] Lock the components
- [ ] Check the repository status of `r-project` (no pending "Commit" or "Update")
- [ ] Back up the `base-r-gui` repository on the server
- [ ] Post in the `#translation` channel on [Zulip](https://contributor.r-project.org/zulip) that the base R components are locked (with a link to this issue)

### Prepare the patch
- [ ] Clone the Weblate repo and fetch the SVN mirror (`r-devel/r-svn`)
- [ ] Check that the SVN mirror and Weblate are up to date with the SVN trunk (if Weblate is behind, check if the missing revisions changed any `.po` files)
- [ ] Create a working branch from the Weblate repo
- [ ] Create a raw patch, before changing any files (optional), and check the size
- [ ] Run `tools::checkPoFiles("")`, and fix problems if needed
- [ ] Leave out noise:
  - [ ] Remove new `.po` files with no translations
  - [ ] Remove changes only in the header
  - [ ] Remove changes only in line wrapping
  - [ ] Remove resurrected obsolete strings
  - [ ] Check the fuzzy flags (leave out automated changes)
  - [ ] Check the source references (`#:`)
- [ ] Fix the Report-Msgid-Bugs-To header (back to bugs.r-project.org)
- [ ] Run `msgfmt -c` and fix errors if needed (e.g. duplicate messages)
- [ ] Check that all the `.po` files in the patch are in UTF-8
- [ ] Generate the patch (`git diff svn/main --no-prefix -- '*.po'`)
- [ ] Test that the patch applies to a fresh checkout of the SVN trunk (`patch -p0 --dry-run`)

### Send
- [ ] Generate the Weblate report for the period since the last patch (translators' credit)
- [ ] Share the translators' credits in the `#translation` channel on Zulip
- [ ] Share the patch with R Core


### After the patch is applied
- [ ] Update in Weblate and check that there are no conflicts
- [ ] Unlock the components
- [ ] Respond to the message sent in the `#translation` channel on Zulip, saying that the base R components are unlocked
