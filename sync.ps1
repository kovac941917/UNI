param([string]$msg = "chore: update MATLAB step")
git add .
if (-not (git diff --cached --quiet)) {
  git commit -m $msg
}
git pull --rebase origin main
git push origin main