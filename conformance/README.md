# Conformance

`run.sh` runs `basilisk::decode_forgiving` on every case of web-platform-tests' forgiving-base64 list and
fails if one gives another result. It needs an installed RattleRack SDK 0.1.0.

| File | From |
|---|---|
| `wpt/base64.json`, 80 cases | [web-platform-tests](https://github.com/web-platform-tests/wpt) at `6b199f22bf686136202e5c769181b37d5eff4fea`, `fetch/data-urls/resources/base64.json` |
| `wpt/LICENSE.md` | Its licence, BSD-3-Clause, at the same commit |

`SHA256SUMS` pins both. None of this folder is part of the basilisk package.
