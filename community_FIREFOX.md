# Firefox Privacy & Security Guide

Your browser is where most of your privacy exposure happens. These steps take
about 15 minutes and make a significant difference.

---

## Step 1 — Install these extensions

Open Firefox and install each of these. Click the link, then click
"Add to Firefox":

### Essential (install these first)

**1. uBlock Origin**
[addons.mozilla.org/firefox/addon/ublock-origin](https://addons.mozilla.org/en-US/firefox/addon/ublock-origin/)

Blocks ads, trackers, and malicious sites. The single most impactful
privacy extension you can install. Free, open source, used by tens of
millions of people. After installing, no configuration needed — it works
immediately.

**2. Bitwarden**
[addons.mozilla.org/firefox/addon/bitwarden-password-manager](https://addons.mozilla.org/en-US/firefox/addon/bitwarden-password-manager/)

Password manager extension. Once you create a Bitwarden account (free at
bitwarden.com), this fills in passwords automatically and generates strong
unique passwords for every site. Stop reusing passwords.

**3. Firefox Multi-Account Containers**
[addons.mozilla.org/firefox/addon/multi-account-containers](https://addons.mozilla.org/en-US/firefox/addon/multi-account-containers/)

Made by Mozilla (the people who make Firefox). Creates isolated "containers"
for different parts of your browsing. Sites in different containers cannot
see each other's cookies or track you across them.

Example setup:
- Personal container — general browsing
- Shopping container — Amazon, eBay etc.
- Banking container — your bank, completely isolated
- Work container — work sites

**4. Facebook Container**
[addons.mozilla.org/firefox/addon/facebook-container](https://addons.mozilla.org/en-US/firefox/addon/facebook-container/)

Also made by Mozilla. Automatically opens Facebook, Instagram, and WhatsApp
in an isolated container so they cannot track what you do on other sites.
Install and forget — it works automatically.

### Recommended

**5. LocalCDN**
[addons.mozilla.org/firefox/addon/localcdn-fork-of-decentraleyes](https://addons.mozilla.org/en-US/firefox/addon/localcdn-fork-of-decentraleyes/)

Many websites load common code libraries (like jQuery) from Google or
Cloudflare servers, which lets those companies track you across the web.
LocalCDN serves those same libraries from your own computer instead,
preventing that tracking. Install and forget — no configuration needed.

---

## Step 2 — Change these Firefox settings

Open Firefox Settings (hamburger menu → Settings):

### Privacy & Security tab

Scroll to **Enhanced Tracking Protection**:
- Select **Strict** (not Standard)
- This blocks more trackers with minimal impact on browsing

Scroll to **Firefox Data Collection and Use**:
- Uncheck everything:
  - [ ] Allow Firefox to send technical and interaction data to Mozilla
  - [ ] Allow Firefox to install and run studies
  - [ ] Allow Firefox to send backfire crash reports
  - [ ] Allow Firefox to make personalized extension recommendations

Scroll to **HTTPS-Only Mode**:
- Select **Enable HTTPS-Only Mode in all windows**
- This ensures your connection to websites is always encrypted

### Search tab

Scroll to **Search Bar**:
- Consider switching your default search engine to **DuckDuckGo**
  (doesn't track your searches) or **Brave Search**
- Google tracks every search you make

### Home tab

Scroll to **Firefox Home Content**:
- Uncheck **Sponsored shortcuts**
- Uncheck **Recommended by Pocket** (or disable Pocket entirely)

---

## Step 3 — Enable DNS over HTTPS

DNS is the system that translates website names (like google.com) into
addresses your computer can connect to. By default, these lookups are
unencrypted — your ISP can see every site you visit.

DNS over HTTPS encrypts these lookups.

In Firefox Settings → **Privacy & Security** → scroll to **DNS over HTTPS**:
- Select **Max Protection**
- Provider: choose **Cloudflare** or type in `https://dns.quad9.net/dns-query`
  for Quad9 (privacy-focused, blocks malicious domains)

---

## Step 4 — Review uBlock Origin settings (optional)

uBlock Origin works great out of the box, but you can make it stronger:

1. Click the uBlock Origin icon in your toolbar
2. Click the settings gear icon
3. Go to **Filter lists** tab
4. Enable additional lists:
   - Under **Privacy**: enable **AdGuard Tracking Protection**
   - Under **Malware domains**: enable all options

---

## What these extensions don't do

These extensions protect your privacy while browsing but they don't:
- Hide your IP address (you need a VPN for that — see README)
- Encrypt your internet traffic (VPN does this)
- Protect you on other browsers or apps

---

## A note on browser fingerprinting

Even with all tracking blocked, websites can sometimes identify you by your
browser's unique characteristics (screen size, fonts, plugins, etc.). This
is called "browser fingerprinting."

If this concerns you, consider also using **Firefox with the arkenfox
user.js** (for technical users) or switching to **LibreWolf** (a
privacy-hardened Firefox fork). Ask an AI to explain these options if
you're interested.

---

## Getting help

Not sure what something means? Ask an AI like [Claude](https://claude.ai)
or [ChatGPT](https://chatgpt.com) — paste your question in plain English
and they'll explain it clearly.
