#!/usr/bin/env bash
# 냥이코인 GitHub Pages 배포 — 저장소(nyangcoin)가 생긴 뒤 한 번에 실행하는 스크립트
# 사용법: bash /workspace/nyangcoin/deploy.sh
set -u
OWNER="cwwtys24vt-svg"
REPO="nyangcoin"
DIR="/workspace/nyangcoin"
URL="https://${OWNER}.github.io/${REPO}/"

cd "$DIR" || exit 1

echo "== 1. 원격 확인 =="
git remote set-url origin "https://github.com/${OWNER}/${REPO}.git" 2>/dev/null || git remote add origin "https://github.com/${OWNER}/${REPO}.git"
if ! git ls-remote origin >/dev/null 2>&1; then
  echo "!! 저장소가 없거나 Pickle 앱 접근 권한이 없습니다."
  echo "   -> github.com/settings/installations 에서 Pickle > Configure > ${REPO} 추가 필요"
  exit 2
fi

echo "== 2. 푸시 =="
git push -u origin main || { echo "!! 푸시 실패 (쓰기 권한 확인 필요)"; exit 3; }

echo "== 3. Pages 활성화 (main / root) =="
gh api -X POST "repos/${OWNER}/${REPO}/pages" \
  -H "Accept: application/vnd.github+json" \
  --input - <<'JSON'
{"source":{"branch":"main","path":"/"}}
JSON
rc=$?
if [ $rc -ne 0 ]; then
  echo "-> 이미 켜져 있거나 API 권한 없음. 현재 설정을 다시 확인합니다."
  gh api "repos/${OWNER}/${REPO}/pages" 2>&1 | head -5
fi

echo "== 4. 배포 상태 대기 =="
for i in $(seq 1 20); do
  st=$(gh api "repos/${OWNER}/${REPO}/pages" --jq '.status + " " + (.html_url // "")' 2>/dev/null)
  echo "[$i] $st"
  case "$st" in
    built*) break ;;
  esac
  sleep 10
done

echo "== 5. 실제 URL 확인 =="
for i in $(seq 1 18); do
  code=$(curl -s -o /dev/null -w '%{http_code}' "$URL")
  echo "[$i] $URL -> $code"
  [ "$code" = "200" ] && break
  sleep 10
done

echo "== 6. 자산 확인 =="
for f in "" index.html manifest.json sw.js icon-192.png icon-512.png mochi.jpg mochi-happy.jpg; do
  echo "$f -> $(curl -s -o /dev/null -w '%{http_code} %{content_type}' "${URL}${f}")"
done
