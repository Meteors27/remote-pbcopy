#!/bin/bash
# remote-pbcopy installer
# Installs an OSC 52-based pbcopy on a remote Linux machine so that
# piped output is sent to your local Mac clipboard over SSH.
#
# Usage (run on the remote machine):
#   bash install.sh
#   bash install.sh --shell zsh    # specify shell config file
#   bash install.sh --verify       # check existing install, don't change anything

set -euo pipefail

SHELL_RC=""
VERIFY_ONLY=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    --shell)
      shift
      case "$1" in
        bash) SHELL_RC="$HOME/.bashrc" ;;
        zsh)  SHELL_RC="$HOME/.zshrc"  ;;
        *) echo "Error: unsupported shell: $1"; exit 1 ;;
      esac
      ;;
    --verify)
      VERIFY_ONLY=true
      ;;
    *)
      echo "Usage: $0 [--shell bash|zsh] [--verify]"
      exit 1
      ;;
  esac
  shift
done

if [[ -z "$SHELL_RC" ]]; then
  current_shell=$(basename "${SHELL:-/bin/bash}")
  case "$current_shell" in
    zsh)  SHELL_RC="$HOME/.zshrc"  ;;
    bash) SHELL_RC="$HOME/.bashrc" ;;
    *)    SHELL_RC="$HOME/.bashrc" ;;
  esac
fi

# ── Verify mode ───────────────────────────────────────────────────────────────
if $VERIFY_ONLY; then
  echo "=== Checking pbcopy installation ==="
  if [[ -x /usr/local/bin/pbcopy ]]; then
    echo "✓ /usr/local/bin/pbcopy exists and is executable"
  else
    echo "✗ /usr/local/bin/pbcopy not found"
  fi

  echo ""
  echo "=== Checking cpy alias ==="
  if grep -q "alias cpy=" "$SHELL_RC" 2>/dev/null; then
    echo "✓ cpy alias found in $SHELL_RC"
  else
    echo "✗ cpy alias not found in $SHELL_RC"
  fi

  echo ""
  echo "=== Functional test ==="
  test_str="pbcopy-test-$(date +%s)"
  echo "Sending test string to clipboard: $test_str"
  echo "$test_str" | /usr/local/bin/pbcopy 2>/dev/null \
    && echo "✓ OSC 52 sequence sent — paste with Cmd+V on your Mac to verify" \
    || echo "✗ Send failed"
  exit 0
fi

# ── Install mode ──────────────────────────────────────────────────────────────
echo "=== Installing remote-pbcopy ==="
echo "Shell config: $SHELL_RC"
echo ""

# Step 1: install pbcopy
echo "Step 1/3: Installing /usr/local/bin/pbcopy ..."
sudo tee /usr/local/bin/pbcopy > /dev/null << 'PBCOPY_EOF'
#!/bin/bash
printf "\033]52;c;$(cat | base64 | tr -d '\n')\a"
PBCOPY_EOF
sudo chmod +x /usr/local/bin/pbcopy
echo "✓ pbcopy installed"

# Step 2: add cpy alias
echo ""
echo "Step 2/3: Configuring cpy alias ..."
if grep -q "alias cpy=" "$SHELL_RC" 2>/dev/null; then
  echo "  Already present, skipping"
else
  cat >> "$SHELL_RC" << 'ALIAS_EOF'

# remote clipboard: tee to stdout AND copy
alias cpy='tee >(pbcopy)'
ALIAS_EOF
  echo "✓ cpy alias added to $SHELL_RC"
fi

# Step 3: verify
echo ""
echo "Step 3/3: Verifying ..."
if [[ -x /usr/local/bin/pbcopy ]]; then
  echo "✓ /usr/local/bin/pbcopy is executable"
else
  echo "✗ Installation may have failed — check sudo permissions"
  exit 1
fi

echo ""
echo "=== Done ==="
echo ""
echo "Reload your shell config:"
echo "  source $SHELL_RC"
echo ""
echo "Usage:"
echo "  echo 'hello' | pbcopy        # copy to clipboard (no terminal output)"
echo "  ls -la | cpy                 # show output AND copy (after sourcing)"
echo ""
echo "Mac prerequisite: iTerm2 → Settings → General → Selection"
echo "  → enable 'Applications in terminal may access clipboard'"
