# upload a finished version: source to main, ZIP as a release.  usage: publish.sh 1.0.1 "what is new"
export GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never; set -e; cd "$(dirname "$0")/.."; V=$1; Z=dist/GalacticOverrun-$V.zip; [ -f "$Z" ] || { echo "$Z is missing"; exit 1; }
if grep -rliE "users.${USERNAME}|@gmail" game tools *.md *.txt --exclude-dir=.godot --exclude=publish.sh --exclude=pack.sh; then echo "private details in the files above, nothing uploaded"; exit 1; fi
git add -A; git diff --cached --quiet || git commit -qm "Galactic Overrun $V: $2" -m "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
git -c credential.helper= -c credential.helper='!gh auth git-credential' push -q origin HEAD:main
gh release view "v$V" >/dev/null 2>&1 && { echo "release v$V exists, not overwritten"; exit 1; }
gh release create "v$V" --draft --target main --title "Galactic Overrun $V" --notes "$2"
gh release upload "v$V" "$Z"; gh release edit "v$V" --draft=false --latest
gh release view "v$V" --json url,isDraft,assets --jq '.url, .isDraft, (.assets[]|"\(.name) \(.size)")'; git status -sb | head -3
