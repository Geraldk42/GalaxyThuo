#!/usr/bin/env bash
set -e

# ==============================================================================
# Mautamu POS — Fast Local Pre-Flight Check
# Run this locally before pushing commits or tags to save GitHub Actions minutes.
# ==============================================================================

BOLD="\033[1m"
GREEN="\033[0;32m"
RED="\033[0;31m"
YELLOW="\033[0;33m"
CYAN="\033[0;36m"
NC="\033[0m"

echo -e "${BOLD}${CYAN}======================================================${NC}"
echo -e "${BOLD}${CYAN}  Mautamu POS — Pre-Push Quality & Build Pre-Flight   ${NC}"
echo -e "${BOLD}${CYAN}======================================================${NC}"

# 1. Check App Version in pubspec.yaml
echo -e "\n${BOLD}[1/4] Checking pubspec.yaml version...${NC}"
VERSION_LINE=$(grep '^version: ' pubspec.yaml | sed 's/version: //')
VERSION_NAME=$(echo "$VERSION_LINE" | cut -d'+' -f1 | tr -d ' \r\n')
VERSION_CODE=$(echo "$VERSION_LINE" | cut -d'+' -f2 | tr -d ' \r\n')
echo -e "  Current Version: ${GREEN}v${VERSION_NAME}+${VERSION_CODE}${NC}"

# Optional tag check if passed as $1
if [ -n "$1" ]; then
  EXPECTED_TAG="v${VERSION_NAME}"
  if [ "$1" != "$EXPECTED_TAG" ]; then
    echo -e "  ${RED}❌ Error: Tag '$1' does not match pubspec.yaml version '${EXPECTED_TAG}'!${NC}"
    echo -e "  Please update pubspec.yaml or the git tag before pushing."
    exit 1
  else
    echo -e "  ${GREEN}✅ Tag matches pubspec.yaml version ($1)${NC}"
  fi
fi

# 2. Check for leftover merge markers or conflict artifacts
echo -e "\n${BOLD}[2/4] Checking for conflict markers...${NC}"
if grep -rnw --exclude-dir={.git,build,.dart_tool,scripts} . -e "<<<<<<< HEAD" 2>/dev/null; then
  echo -e "  ${RED}❌ Error: Found unresolved git merge conflict markers!${NC}"
  exit 1
fi
echo -e "  ${GREEN}✅ Clean workspace (no conflict markers).${NC}"

# 3. Static Code Analysis (flutter analyze)
echo -e "\n${BOLD}[3/4] Running Static Analysis (flutter analyze)...${NC}"
if flutter analyze; then
  echo -e "  ${GREEN}✅ Zero lint or analysis errors found.${NC}"
else
  echo -e "  ${RED}❌ Error: flutter analyze reported issues! Fix them before pushing.${NC}"
  exit 1
fi

# 4. Automated Unit Tests (flutter test)
echo -e "\n${BOLD}[4/4] Running Automated Unit Tests (flutter test)...${NC}"
if flutter test; then
  echo -e "  ${GREEN}✅ All unit tests passed cleanly.${NC}"
else
  echo -e "  ${RED}❌ Error: One or more unit tests failed! Fix them before pushing.${NC}"
  exit 1
fi

echo -e "\n${BOLD}${GREEN}======================================================${NC}"
echo -e "${BOLD}${GREEN}  🚀 PRE-FLIGHT PASSED! Safe to push to GitHub.       ${NC}"
echo -e "${BOLD}${GREEN}======================================================${NC}"
