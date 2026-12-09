# GitHub Pages project home

Date: 2026-12-09

## Changes

- `site/index.html` and `site/styles.css`: Add a responsive project home that
  links to the VS Code Marketplace, Cubase driver release, and GENOME guide.
- `README.md`: Link to the project home and the published VS Code extension.
- `scripts/build-pages.sh`: Assemble only the public landing page and its
  approved branding assets. No source code or repository documentation is
  included in the Pages artifact.
- `.github/workflows/publish-pages.yml`: Deploy changes affecting the site
  from `main` to GitHub Pages without building or publishing an extension.

## Preview locally

From the repository root, run:

```sh
preview_directory=$(mktemp -d)
sh scripts/build-pages.sh "$preview_directory/midi-control-fcb1010"
python3 -m http.server 8000 --bind 127.0.0.1 --directory "$preview_directory"
```

Open `http://127.0.0.1:8000/midi-control-fcb1010/`. Stop the server with Ctrl+C.

## Enable deployment

In the repository's [Pages settings](https://github.com/jfheinrich-eu/midi-control-fcb1010/settings/pages),
set **Build and deployment > Source** to **GitHub Actions**. The first merge to
`main` triggers deployment. If Pages is enabled after the merge, run
**Publish project website** from `main` in the Actions tab. Confirm that the
deployment succeeded and that the [public project home](https://jfheinrich-eu.github.io/midi-control-fcb1010/)
and its Marketplace button open as expected.

## Validation

- `make check`, `git diff --check`, and shell syntax checks passed.
- Local HTTP checks passed for the project subpath, anchors, assets, and
  Marketplace links. Chrome layout checks passed at 390 px and 1100 px.
- The public URL is not verified until the Pages workflow has run successfully.
