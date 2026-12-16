#!/usr/bin/env python3
"""dotfiles の禁止語(~/.dotfiles_private/gitleaks.toml)に足す候補を探す。

~/.dotfiles_private/gitleaks-sources.txt に書いたフォルダ(組織ごとのリポジトリ置き場)から、
- フォルダ名(組織名)とリポジトリ名。枝番(-i123, -t1234, -pr12, _bk, -orig など)は落として元の名前にまとめる
- 主なファイル(README、設定の見本、compose、settings など)に出てくるドメイン
を集め、gitleaks.toml のどのルールの regex にも当たらず、gitleaks-ignore.txt にも無いものだけを出す。

禁止語にするかどうかの判断はしない(一般的な語の見分けは人か Claude がやる)。標準ライブラリだけで動く。
usage: find_candidates.py [--json]
"""
import json
import re
import sys
from collections import defaultdict
from pathlib import Path

PRIVATE = Path.home() / ".dotfiles_private"
CONFIG = PRIVATE / "gitleaks.toml"
SOURCES = PRIVATE / "gitleaks-sources.txt"
IGNORE = PRIVATE / "gitleaks-ignore.txt"

# リポジトリ名の枝番(作業用のコピーやブランチ用の clone)。最初に当たったところから後ろを落とす
SUFFIX = re.compile(
    r"(?:[-_](?:i|t|pr|issue)\d+|[-_](?:bk|orig|new|copy|tmp|old)\d*|[-_]bk\d{6,}|[-_]review\d*|[-_]codespace\d*|[-_]\d{8}).*$",
    re.I,
)
# ドメインを探すファイル
FILE_GLOBS = ["README*", "*.example", ".env.sample", "docker-compose*.yml", "compose*.yml", "settings*.py",
              "*.tfvars", "nuxt.config.*", "package.json", "pyproject.toml"]
DOMAIN = re.compile(r"\b[a-z0-9][a-z0-9-]*(?:\.[a-z0-9-]+)*\.(?:co\.jp|ne\.jp|or\.jp|jp|com|net|io|dev|app|cloud)\b")
# 公開サービスのドメイン(顧客のものではない)。後ろの一致で外す
PUBLIC = """github gitlab google googleapis gstatic youtube amazonaws awsstatic aws.amazon example python pypi
readthedocs docker npmjs nodejs yarnpkg unpkg jsdelivr cdnjs slack sentry microsoft visualstudio apple cloudflare
w3 schema mozilla stackoverflow shields herokuapp localhost nuxt nuxtjs vuejs vuetifyjs vitejs unjs djangoproject
postgresql mysql redis nginx ubuntu debian jquery bootstrap fontawesome twitter facebook hubspot stripe gmail
outlook zoom notion atlassian circleci codecov coveralls travis wikipedia openai anthropic claude vercel netlify
typekit adobe letsencrypt kubernetes terraform hashicorp astral nextjs reactjs tailwindcss playwright cypress
eslint prettier babeljs webpack rollupjs svelte yahoo line.me qiita zenn connpass hatena medium serverless
localstack socket.dev 1password auth0 qdrant joelonsoftware env.dev ecschedule.dev amazonses pkg.dev gcr.io
cacoo sheetjs dependency-groups.dev poetry.group.dev draw.io hotmail.co.jp mail.com note.com pyup.io sendgrid.net
travis-ci githubusercontent classmethod.jp layerx.co.jp hogehoge.com test-line-api.com""".split()
# 作業用の番号だけの名前(i500-orig → i500 など)は候補にしない
NUMBERED = re.compile(r"^(?:i|t|pr|issue)\d+$", re.I)


def load_rules():
    """gitleaks.toml の regex(''' で囲んだもの)を Python の正規表現にする。Go の書き方とほぼ同じ"""
    text = CONFIG.read_text(encoding="utf-8")
    pats = re.findall(r"^regex\s*=\s*'''(.*?)'''", text, re.M)
    out = []
    for p in pats:
        try:
            out.append(re.compile(p))
        except re.error as e:
            print(f"注意: 読めない regex を飛ばした: {p[:60]} ({e})", file=sys.stderr)
    return out


def load_list(path):
    if not path.exists():
        return []
    return [x.strip() for x in path.read_text(encoding="utf-8").splitlines() if x.strip() and not x.startswith("#")]


def covered(word, rules, ignore):
    w = word.lower()
    return w in ignore or any(r.search(word) for r in rules)


def is_public(domain):
    return any(domain == p or domain.endswith("." + p) or domain.startswith(p + ".") or f".{p}." in f".{domain}."
               for p in PUBLIC)


def main():
    for f in (CONFIG, SOURCES):
        if not f.exists():
            sys.exit(f"{f} がない")
    rules = load_rules()
    ignore = {x.lower() for x in load_list(IGNORE)}
    names, domains = defaultdict(set), defaultdict(set)
    for src in load_list(SOURCES):
        base = Path(src).expanduser()
        if not base.is_dir():
            print(f"注意: {base} がない", file=sys.stderr)
            continue
        names[base.name].add("(組織名)")
        for repo in sorted(p for p in base.iterdir() if p.is_dir() and not p.name.startswith((".", "_"))):
            names[SUFFIX.sub("", repo.name)].add(f"{base.name}/{repo.name}")
            for g in FILE_GLOBS:
                for f in list(repo.glob(g)) + list(repo.glob(f"*/{g}")):
                    if "node_modules" in f.parts or not f.is_file() or f.stat().st_size > 2_000_000:
                        continue
                    for d in set(DOMAIN.findall(f.read_text(encoding="utf-8", errors="ignore").lower())):
                        if not is_public(d):
                            domains[d].add(f"{base.name}/{repo.name}")
    new_names = {n: sorted(r) for n, r in names.items() if n and not NUMBERED.match(n) and not covered(n, rules, ignore)}
    new_domains = {d: sorted(r) for d, r in domains.items() if not covered(d, rules, ignore)}
    if "--json" in sys.argv:
        print(json.dumps({"names": new_names, "domains": new_domains}, ensure_ascii=False, indent=1))
        return
    print(f"# 新しい候補: 名前 {len(new_names)} 件 / ドメイン {len(new_domains)} 件")
    print("## 名前(元のリポジトリ)")
    for n, r in sorted(new_names.items()):
        print(f"- {n}  ({', '.join(r[:3])}{' …' if len(r) > 3 else ''})")
    print("## ドメイン(見つかったリポジトリ)")
    for d, r in sorted(new_domains.items()):
        print(f"- {d}  ({', '.join(r[:3])}{' …' if len(r) > 3 else ''})")


if __name__ == "__main__":
    main()
