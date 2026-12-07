# dm-ticker: news headlines and stock prices as one scrolling line, for the
# simple shell's thin ticker bar (waybar custom module, nix/home/simple-shell.nix).
# Prints the visible window of the line a few times a second; waybar shows
# each line as it comes. Refetches every few minutes.
#
#   dm-ticker --width 160 --symbols SPY,AAPL --feed https://hnrss.org/frontpage
#
# Stocks come from Yahoo Finance's chart endpoint (no key, but unofficial:
# if it stops answering, the stocks drop out and the news keeps going).

import argparse
import html
import json
import sys
import threading
import time
import urllib.request
import xml.etree.ElementTree as ET

UA = {"User-Agent": "Mozilla/5.0 (X11; Linux x86_64) dm-ticker"}
SEP = "   ·   "


def get(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=15) as r:
        return r.read()


def quote(symbol):
    data = json.loads(get(
        f"https://query1.finance.yahoo.com/v8/finance/chart/{symbol}?range=1d&interval=1d"))
    meta = data["chart"]["result"][0]["meta"]
    price = meta["regularMarketPrice"]
    prev = meta.get("chartPreviousClose") or meta.get("previousClose") or price
    change = (price - prev) / prev * 100 if prev else 0
    arrow = "▲" if change >= 0 else "▼"
    return f"{symbol} {price:,.2f} {arrow}{abs(change):.2f}%"


def headlines(url, count):
    root = ET.fromstring(get(url))
    # RSS (<item><title>) or Atom (<entry><title>)
    titles = [t.text for t in root.iter() if t.tag.rsplit("}", 1)[-1] == "title" and t.text]
    return [html.unescape(t.strip()) for t in titles[1:count + 1]]  # [0] is the feed's own title


def fetch(args):
    items = []
    for s in args.symbols:
        try:
            items.append(quote(s))
        except Exception:
            pass
    for f in args.feed:
        try:
            items += headlines(f, args.per_feed)
        except Exception:
            pass
    return SEP.join(items) + SEP if items else ""


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--width", type=int, default=160, help="characters shown")
    p.add_argument("--symbols", type=lambda s: [x for x in s.split(",") if x], default=[])
    p.add_argument("--feed", action="append", default=[], help="RSS or Atom URL (repeatable)")
    p.add_argument("--per-feed", type=int, default=8)
    p.add_argument("--refresh", type=int, default=300, help="seconds between fetches")
    p.add_argument("--step", type=float, default=0.15, help="seconds per character")
    args = p.parse_args()

    line = {"text": ""}

    def refresh():
        while True:
            text = fetch(args)
            if text:
                line["text"] = text
            time.sleep(args.refresh if text else 30)

    threading.Thread(target=refresh, daemon=True).start()

    pos = 0
    while True:
        text = line["text"]
        if not text:
            out = "Loading news and prices…"
        else:
            # Repeat the line until it fills the window, then slide over it
            loop = text * (args.width // len(text) + 2)
            pos %= len(text)
            out = loop[pos:pos + args.width]
            pos += 1
        sys.stdout.write(out + "\n")
        sys.stdout.flush()
        time.sleep(args.step)


if __name__ == "__main__":
    main()
