#!/usr/bin/env python3
"""Render the same player information that ships in the iOS app as static HTML."""

import json
from html import escape
from pathlib import Path
from urllib.parse import quote, urlparse

ROOT = Path(__file__).resolve().parents[1]
CONTENT = ROOT / "App/Interface/PlayerInformation.json"
DESTINATION = ROOT / "docs"


def page_html(page, info):
    privacy = page == "privacy"
    title = "Privacy policy" if privacy else "Player support"
    support_link = '<a href="index.html"' + ('>' if privacy else ' aria-current="page">') + 'Player support</a>'
    privacy_link = '<a href="privacy.html"' + (' aria-current="page">' if privacy else '>') + 'Privacy policy</a>'
    intro = (f'<p class="date">Updated {escape(info["updated"])}</p>' if privacy else
             '<p class="intro">For help, feedback or a privacy request, include the room, what happened and your game version. Share only the details needed to understand the problem.</p>')
    email = info["supportEmail"].strip()
    contact = (f'<p class="contact"><a href="mailto:{quote(email, safe="@.+-_")}">Email {escape(email)}</a></p>' if email else '')
    sections = []
    for record in info[page]:
        sections.append(f'<section>\n  <h2>{escape(record["heading"])}</h2>\n  <p>{escape(record["body"])}</p>\n</section>')
    if privacy:
        sections.append('<p class="sources"><a href="https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement">GitHub Privacy Statement</a> · <a href="https://support.apple.com/en-us/108770">Apple’s guide to device backups</a></p>')
    article = '\n'.join(sections)
    return f'''<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="referrer" content="no-referrer">
  <title>{title} · Loom Rush</title>
  <link rel="stylesheet" href="style.css">
</head>
<body>
<header><div class="binding"><span class="game">Loom Rush</span><nav aria-label="Player information">{support_link}{privacy_link}</nav></div></header>
<main>
  <h1>{title}</h1>
  {intro}
  {contact}
  {article}
</main>
</body>
</html>
'''


def main():
    info = json.loads(CONTENT.read_text())
    email = info['supportEmail']
    site = urlparse(info['siteURL'])
    if not email or email.count('@') != 1 or any(c.isspace() for c in email):
        raise SystemExit('Set the monitored public supportEmail in App/Interface/PlayerInformation.json.')
    if site.scheme != 'https' or not site.hostname or site.query or site.fragment:
        raise SystemExit('Set siteURL to the public HTTPS site directory in App/Interface/PlayerInformation.json.')
    for page, filename in [('support', 'index.html'), ('privacy', 'privacy.html')]:
        (DESTINATION / filename).write_text(page_html(page, info), encoding='utf-8')


if __name__ == '__main__':
    main()
