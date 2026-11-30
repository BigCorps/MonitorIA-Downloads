# Revalidação Android PDV code 26

Aplique `03-revalidation.patch` à branch `validate/android-pdv-024`, sobre o commit público `bba45d5d2c07a39978959de994705cacc6a39f6b`. O patch fixa a origem privada em `db7ef25c65c4447b9385ddc5eaf97c1225c9fff8` e acrescenta o diagnóstico sanitizado da condição que falhar.

```bash
git fetch origin docs/android-pdv-024-handoff validate/android-pdv-024
git switch validate/android-pdv-024
git pull --ff-only
patchfile="$(mktemp)"
git show origin/docs/android-pdv-024-handoff:docs/android/pdv-0.2.24/03-revalidation.patch > "$patchfile"
git apply --check "$patchfile"
git apply "$patchfile"
git add .github/workflows/validate-android-pdv-024.yml
git commit -m "ci(android): revalidate code 26 with phase diagnostics"
git push origin HEAD:refs/heads/validate/android-pdv-024
```

Confira o run do novo SHA público em Actions. Se o teste falhar, procure `PDV link recovery failed gate=` no resumo dos logs. Somente as condições enumeradas chegam ao log público. Este passo executa a validação.
