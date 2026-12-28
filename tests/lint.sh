#!/bin/sh
# Check the shell files, the workflows, and the rules for text.
. "$(dirname "$0")/lib.sh"
cd "$HOME_DIR"

check "shellcheck" shellcheck -x -P SCRIPTDIR -S warning armature tools/*.sh tests/*.sh modules/*/scripts/*.sh .github/*.sh
if command -v actionlint >/dev/null; then check "actionlint" actionlint .github/workflows/*.yml; fi

# The files that the kit wrote, without the texts and the data of others.
git ls-files -co --exclude-standard | grep -v -e '/licenses/' -e '^LICENSE' -e '\.pem$' -e '\.png$' >"$T/files"
no_em_dash() { ! tr '\n' '\0' <"$T/files" | xargs -0 grep -n "$(printf '\342\200\224')"; }
check "no em-dash" no_em_dash
no_sdk() { ! git ls-files -co --exclude-standard | grep -i -e '\.sdk/' -e '\.tbd$' -e '^sdks'; }
check "no SDK in git" no_sdk

# Each module has its documents, and the license list names it.
for conf in modules/*/module.conf; do
    module=$(basename "$(dirname "$conf")")
    check "$module has a README" [ -f "modules/$module/README.md" ]
    check "$module has tests" [ -d "modules/$module/tests" ]
    for file in modules/"$module"/licenses/*; do
        if [ -f "$file" ]; then check "THIRD-PARTY.md names $file" has "$file" THIRD-PARTY.md; fi
    done
done
finish
