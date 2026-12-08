#!/usr/bin/env bash
# 냥이코인 배포 스크립트
# - main : 원본(작업용). 여기에 파일을 고치고 커밋한다.
# - gh-pages : 실제로 공개되는 사이트 (GitHub Pages 소스 = gh-pages / root)
#
# 사용법: bash /workspace/nyangcoin/deploy.sh
# 결과 주소: https://cwwtys24vt-svg.github.io/nyangcoin/
set -eu
DIR="/workspace/nyangcoin"
BRANCH="gh-pages"
URL="https://cwwtys24vt-svg.github.io/nyangcoin/"

cd "$DIR"

echo "== 1. main 올리기 =="
git push origin main

echo "== 2. gh-pages 로 사이트 파일 복사 =="
WORK=$(mktemp -d)
git worktree add -q -B "$BRANCH" "$WORK" 2>/dev/null || git worktree add -q "$WORK" "$BRANCH"
# git 폴더를 뺀 사이트 파일만 옮긴다 (deploy.sh, .github 는 공개 사이트에 안 올림)
tar -cf - --exclude=.git --exclude=deploy.sh --exclude=.github . | (cd "$WORK" && tar -xf -)
# gh-pages 에만 있던 죽은 파일 정리
(cd "$WORK" && git ls-files | while read -r f; do [ -e "$f" ] || git rm -q --cached "$f"; done)

cd "$WORK"
git add -A
if git diff --cached --quiet; then
  echo "   (바뀐 내용 없음)"
else
  git -c commit.gpgsign=false commit -q -m "배포: $(date '+%Y-%m-%d %H:%M')"
  git push origin "$BRANCH"
  echo "   푸시 완료"
fi
cd "$DIR"
git worktree remove --force "$WORK" 2>/dev/null || true

echo "== 3. 배포 상태 확인 =="
for i in $(seq 1 24); do
  st=$(gh api "repos/cwwtys24vt-svg/nyangcoin/pages" --jq '.status' 2>/dev/null || echo "?")
  code=$(curl -s -o /dev/null -w '%{http_code}' "$URL")
  echo "[$i] pages=$st url=$code"
  [ "$st" = "built" ] && [ "$code" = "200" ] && break
  sleep 10
done
echo "주소: $URL"
