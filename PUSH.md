# Pushing this to a private GitHub repo

Already a git repo with commits. To publish privately on your account:

## With the GitHub CLI (easiest)

```bash
gh repo create umbral-hollow --private --source=. --remote=origin --push
```

## Plain git

1. Create an empty **private** repo `umbral-hollow` at https://github.com/new
   (no README/license — they already exist here).
2. Then:

```bash
git remote add origin git@github.com:<your-username>/umbral-hollow.git
git push -u origin main
```

## Run it after cloning

```bash
npm install
npm start        # desktop app (Electron)
# or
npm run dev      # browser at http://localhost:5173
npm test         # 25 logic + integration tests
```
