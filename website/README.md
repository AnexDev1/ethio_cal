# Zare website

Plain HTML, CSS and JavaScript in `public`, with nothing to build. It is live at https://zareapp.pages.dev. The privacy policy is `public/privacy.html` and the terms are `public/terms.html`; keep `docs/PRIVACY.md` and `docs/TERMS.md` the same.

## Put it online

**Cloudflare Pages (free).** In this folder, run:

```powershell
npx --yes wrangler@4 pages deploy --branch main --commit-dirty=true
```

**Anywhere else.** Upload the contents of `public` to Netlify, GitHub Pages, Vercel or any web host. Then replace `https://zareapp.pages.dev` in the pages with your address.

## When the app is on Google Play

In `public/index.html`, change `data-play="soon"` to `data-play="live"` and deploy again. The buttons then link to the store.
