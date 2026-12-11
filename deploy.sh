#!/bin/bash
# ccadong2-hub.github.io 배포 스크립트
# 전제: https://github.com/ccadong2-hub/ccadong2-hub.github.io 저장소가 존재해야 함(사용자가 GitHub에서 생성)
set -u
cd "$(dirname "$0")"
REPO="ccadong2-hub/ccadong2-hub.github.io"

echo "== 1) push =="
git push -u origin main || { echo "push 실패: 저장소 미생성 또는 Pickle GitHub App 접근 범위 확인 필요"; exit 1; }

echo "== 2) Pages 활성화 =="
if gh api "repos/$REPO/pages" >/dev/null 2>&1; then
  echo "이미 활성화됨"
  gh api "repos/$REPO/pages" --jq '{status, html_url, source}' 2>/dev/null
else
  gh api -X POST "repos/$REPO/pages" \
    -f build_type=legacy \
    -f 'source[branch]=main' \
    -f 'source[path]=/' 2>&1 | head -c 800
fi

echo
echo "== 3) 배포 상태 확인 =="
for i in 1 2 3 4 5 6; do
  sleep 10
  code=$(curl -s -o /dev/null -w '%{http_code}' -L https://ccadong2-hub.github.io/)
  echo "try $i: HTTP $code"
  [ "$code" = "200" ] && break
done
curl -sI https://ccadong2-hub.github.io/ | head -5
