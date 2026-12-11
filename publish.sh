#!/bin/bash
# 왕짱 × 펫헬스케어아카데미 통합 홈페이지 → GitHub Pages 게시 스크립트
# 사용법:
#   ./publish.sh ccadong2-hub/ccadong2-hub.github.io        # 사용자 사이트 → https://ccadong2-hub.github.io/
#   ./publish.sh ccadong2-hub/wangzzang-home               # 프로젝트 사이트 → https://ccadong2-hub.github.io/wangzzang-home/
set -u
cd "$(dirname "$0")"

REPO="${1:-ccadong2-hub/ccadong2-hub.github.io}"
OWNER="${REPO%%/*}"
NAME="${REPO##*/}"
if [ "$NAME" = "$OWNER.github.io" ]; then
  BASE="https://$OWNER.github.io/"
else
  BASE="https://$OWNER.github.io/$NAME/"
fi
SRC="../../mini-apps/wangzzang-pet-group"

echo "== 대상 저장소: $REPO"
echo "== 사이트 주소: $BASE"

# 1) 최신 원본 복사
mkdir -p assets
cp "$SRC/index.html" "$SRC/robots.txt" "$SRC/sitemap.xml" ./ || { echo "원본 복사 실패"; exit 1; }
cp -r "$SRC/assets/." ./assets/ || { echo "assets 복사 실패"; exit 1; }

# 2) 메타태그·사이트맵을 실제 Pages 주소로 맞춤
python3 - "$BASE" <<'PY'
import sys
base = sys.argv[1]
img = base + 'assets/logo-mark.png'

p = 'index.html'
s = open(p, encoding='utf-8').read()
anchor = '<meta property="og:locale" content="ko_KR">'
add = ('<meta property="og:url" content="%s">\n'
       '<meta property="og:image" content="%s">\n'
       '<meta name="twitter:card" content="summary_large_image">') % (base, img)
if 'rel="canonical"' not in s:
    if anchor in s:
        s = s.replace(anchor, anchor + '\n' + add, 1)
    s = s.replace('<meta name="robots" content="index,follow">',
                  '<link rel="canonical" href="%s">\n<meta name="robots" content="index,follow">' % base, 1)
    open(p, 'w', encoding='utf-8').write(s)

sm = 'sitemap.xml'
t = open(sm, encoding='utf-8').read()
import re
t = re.sub(r'<loc>[^<]*</loc>', '<loc>%s</loc>' % base, t)
open(sm, 'w', encoding='utf-8').write(t)
print('메타태그/사이트맵 반영:', base)
PY

# 3) 커밋 & 푸시
if [ ! -d .git ]; then git init -q -b main; fi
git add -A
git -c user.email="ccadong2@gmail.com" -c user.name="강동훈" commit -q -m "왕짱 × 펫헬스케어아카데미 통합 홈페이지 (GitHub Pages)" || echo "(변경 없음)"
git remote remove origin 2>/dev/null
git remote add origin "https://github.com/$REPO.git"
GIT_TERMINAL_PROMPT=0 git push -u origin main || {
  echo "!! push 실패: 저장소가 없거나(이름 오타), 비공개(private), 또는 Pickle GitHub App 설치 범위 밖."
  echo "   - 공개 전환: 저장소 Settings → General → Danger Zone → Change repository visibility → Public"
  echo "   - App 범위 추가: https://github.com/apps/pickle/installations/new"
  exit 1
}

# 4) GitHub Pages 활성화
if gh api "repos/$REPO/pages" >/dev/null 2>&1; then
  echo "Pages 이미 활성화됨:"; gh api "repos/$REPO/pages" --jq '{status, html_url}' 2>/dev/null
else
  gh api -X POST "repos/$REPO/pages" -f build_type=legacy \
    -f 'source[branch]=main' -f 'source[path]=/' 2>&1 | head -c 600
  echo
  echo "  (pages: write 권한이 없어 실패하면: 저장소 Settings → Pages → Source = Deploy from a branch / main / (root))"
fi

# 5) 실제 접속 검증
for i in 1 2 3 4 5 6 7 8; do
  sleep 10
  code=$(curl -s -o /dev/null -w '%{http_code}' -L "$BASE")
  echo "확인 $i: HTTP $code  ($BASE)"
  [ "$code" = "200" ] && break
done
curl -sI -L "$BASE" | head -6
