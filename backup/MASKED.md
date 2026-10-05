# Masked values in backups

The files in this directory are snapshots of the original shell configuration,
taken before the restructure. Sensitive values were replaced with placeholders.
Nothing else was changed.

| File | Line | Original content | Replacement |
|------|------|------------------|-------------|
| `zshrc` | 122-123 | AWS account id inside the `prdkube` / `stgkube` ARNs | `<AWS_ACCOUNT_ID>` |
| `zshrc` | 172 | Postman mock host URL (`YODA_POSTMAN_HOST`) | `<REDACTED_POSTMAN_MOCK_HOST>` |
| `zshrc` | 175 | Commented `POSTGRES_PASSWORD` value | `<REDACTED>` |
| `zshrc` | 176 | Commented `YTP_EMAIL` value | `<REDACTED>` |
| `zshrc` | 177 | Commented `YTP_PASSWORD` value | `<REDACTED>` |
| `zshrc` | 198 | `GEMINI_API_KEY` slot (placeholder in the original) | `<REDACTED>` |

Other files:

- `zprofile`, `zshenv`: copied verbatim (no secrets found).
- `iterm2.plist`: `plutil -convert xml1` export of
  `~/Library/Preferences/com.googlecode.iterm2.plist`. It was scanned for
  emails, long numeric ids, key/token patterns and URLs; none were found. It
  does contain the local path `/Users/<user>/Projects` as a working directory.

The values themselves are not stored anywhere in this repository. If you need
them again, read them from your password manager. Real values for the new
configuration belong in `zsh/local.zsh` (git-ignored).

## Verify

```sh
diff ~/.zshrc backup/zshrc   # differs only on the lines listed above
```
