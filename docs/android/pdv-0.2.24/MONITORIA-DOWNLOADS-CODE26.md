# MonitorIA Downloads | Android PDV code 26

Fonte privada revisada `e94dc8511704604c7ec75c0a3204a37930a74adf`. Pacote `cam.monitoria.agent.privatepilot`, versão `0.2.24-private`, code `26`. A branch de validação pública começa em `be80f87`. Estes patches contêm os workflows públicos e o teste de atualização assinada.

## 1. Validação técnica no Downloads

Com uma conta autorizada, em um clone novo de `BigCorps/MonitorIA-Downloads`, extraia os dois patches da branch de documentação conforme os comandos abaixo. Confirme que o secret de repositório `MONITORIA_PRIVATE_SOURCE_TOKEN` tem leitura de Contents em `BigCorps/MonitorIA`, com o repositório privado. Use o secret existente da validação anterior.

```bash
git clone https://github.com/BigCorps/MonitorIA-Downloads.git
cd MonitorIA-Downloads
git fetch origin docs/android-pdv-024-handoff
HANDOFF_DIR="$(mktemp -d)"
for patch in 01-validation.patch 02-signing.patch; do
  git show "FETCH_HEAD:docs/android/pdv-0.2.24/$patch" > "$HANDOFF_DIR/$patch"
done
git switch --track origin/validate/android-pdv-024
git apply --check "$HANDOFF_DIR/01-validation.patch"
git apply "$HANDOFF_DIR/01-validation.patch"
git add .github/workflows/validate-android-pdv-024.yml
git commit -m "ci(android): validate reviewed PDV code 26"
VALIDATION_SHA="$(git rev-parse HEAD)"
git push origin HEAD:refs/heads/validate/android-pdv-024
gh run list --repo BigCorps/MonitorIA-Downloads \
  --workflow validate-android-pdv-024.yml --branch validate/android-pdv-024 \
  --commit "$VALIDATION_SHA" --limit 5 --json databaseId,headSha,status,conclusion
```

Aguarde o run desse SHA aparecer, use o `databaseId` como `VALIDATION_RUN` e espere a conclusão com `gh run watch "$VALIDATION_RUN" --repo BigCorps/MonitorIA-Downloads --exit-status`. A assinatura exige `conclusion=success` e sucesso individual da instrumentação Android e dos testes e builds do canal convencional. Se um gate falhar, obtenha o diagnóstico sanitizado do mesmo run antes de continuar.

## 2. Assinatura com a chave de atualização existente

Confira **Settings → Environments → android-private-signing**. A branch `release/android-pdv-024` deve estar autorizada pelos revisores e pelas regras desse ambiente. Use os quatro secrets já existentes `MONITORIA_ANDROID_SIGNING_STORE_B64`, `MONITORIA_ANDROID_STORE_PASSWORD`, `MONITORIA_ANDROID_KEY_ALIAS` e `MONITORIA_ANDROID_KEY_PASSWORD`, e a variável `MONITORIA_ANDROID_CERT_SHA256`. O checkout usa o mesmo token privado somente leitura do passo 1. Mantenha credenciais no GitHub Settings.

Defina `VALIDATION_RUN` com o ID numérico do passo 1. Na revisão validada do clone público, execute:

```bash
git switch -c release/android-pdv-024 "$VALIDATION_SHA"
git apply --check "$HANDOFF_DIR/02-signing.patch"
git apply "$HANDOFF_DIR/02-signing.patch"
python3 - "$VALIDATION_SHA" "$VALIDATION_RUN" <<'PY'
import pathlib, re, sys
sha, run = sys.argv[1:]
assert re.fullmatch(r"[a-f0-9]{40}", sha) and run.isdecimal()
path = pathlib.Path(".github/workflows/sign-android-pdv-024.yml")
text = path.read_text()
assert text.count("VALIDATION_WORKFLOW_SHA") == 1
assert text.count("VALIDATION_RUN_ID") == 1
path.write_text(text.replace("  VALIDATED_WORKFLOW_SHA: VALIDATION_WORKFLOW_SHA",
                             f"  VALIDATED_WORKFLOW_SHA: {sha}")
                    .replace("'VALIDATION_RUN_ID'", f"'{run}'"))
PY
git add .github/workflows/sign-android-pdv-024.yml pdv024-signed-upgrade.sh
git commit -m "ci(android): sign validated PDV code 26 draft"
git push origin HEAD:refs/heads/release/android-pdv-024
```

Aprove o ambiente protegido para esse run. O workflow verifica o SHA privado, o run de validação, a assinatura v2/v3, o pacote e code 26. Ele valida a assinatura e o manifesto do APK anterior no rascunho `android-pdv-0.2.23-b084f31ca53d`, instala a versão 23 num emulador e atualiza com `adb install -r`. O UID precisa ser mantido. Se o rascunho original estiver inacessível, restaure o acesso do job ao artefato original antes de prosseguir.

O resultado autorizado é o rascunho autenticado `android-pdv-0.2.24-e94dc8511704`, com apenas `MonitorIA-Android-PDV-0.2.24-private.apk`, `VERIFIED-RELEASE.json` e `SHA256SUMS.txt`. Baixe os três pela interface de Releases como mantenedor, confira `sha256sum -c SHA256SUMS.txt` e compare pacote, versão, code, SHA de origem e fingerprint com a revisão aprovada. A chave permanece no ambiente protegido. A release deve permanecer como rascunho de piloto.

## 3. Bancada física

Execute a matriz do documento `docs/android/SK210-CODE26-NETWORK-SAFE.md` num SK-210 fora da Dreams Foods. Inclua o uso real do fiscal sob pressão e a atualização com evidências e autorizações já salvas. Registre os resultados de captura, ACK, vendas, contagem visual, retomada do processo, temperatura e estabilidade.

## 4. Autorização final

Com os resultados aprovados, autorize o merge do PR #241 e confirme a compatibilidade operacional do backend antes de marcar a instalação acompanhada na Dreams Foods.
