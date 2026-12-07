const assert = require('node:assert/strict');
const vscode = require('vscode');
const {checkHover} = require('./hover.cjs');

async function waitFor(label, probe) {
  const deadline = Date.now() + 90_000;
  while (Date.now() < deadline) {
    const result = await probe();
    if (result) return result;
    await new Promise(resolve => setTimeout(resolve, 1000));
  }
  assert.fail(`${label} did not become ready`);
}

exports.checkCourse = async (root, document, observations, save, within) => {
  await checkHover(document, observations, save, within);
  const source = document.getText();
  const position = (symbol, offset) => {
    const index = source.indexOf(symbol);
    assert.ok(index >= 0, `Missing Python target ${symbol}`);
    return document.positionAt(index + offset);
  };

  save({stage: 'waiting-for-python-definition'});
  const definitionPosition = position('psycopg.AsyncConnection', 'psycopg.'.length + 1);
  observations.definition = await waitFor('Definition in the locked psycopg installation', async () => {
    const results = await within(vscode.commands.executeCommand('vscode.executeDefinitionProvider',
      document.uri, definitionPosition), 'Python definition request', 10_000);
    return results?.map(result => (result.targetUri || result.uri).path).find(path =>
      path.startsWith(`${root.path}/.venv/`) && path.includes('/psycopg/'));
  });

  save({stage: 'waiting-for-python-completion'});
  const completionPosition = position('httpx.AsyncClient', 'httpx.'.length);
  await waitFor('AsyncClient completion', async () => {
    const results = await within(vscode.commands.executeCommand('vscode.executeCompletionItemProvider',
      document.uri, completionPosition), 'Python completion request', 10_000);
    return results?.items.some(item => (item.label.label ?? item.label) === 'AsyncClient');
  });
  observations.completion = 'AsyncClient';

  save({stage: 'waiting-for-markdownlint'});
  const markdownUri = vscode.Uri.joinPath(root, 'ci-markdown-check.md');
  await within(vscode.workspace.fs.writeFile(markdownUri, Buffer.from('# Heading\n\n### Skipped level\n')),
    'Write Markdown fixture');
  const markdown = await within(vscode.workspace.openTextDocument(markdownUri), 'Open Markdown fixture');
  await within(vscode.window.showTextDocument(markdown), 'Show Markdown fixture');
  const hasDiagnostic = () => vscode.languages.getDiagnostics(markdownUri).some(diagnostic =>
    String(diagnostic.code?.value ?? diagnostic.code).startsWith('MD001'));
  await waitFor('markdownlint MD001 diagnostic', hasDiagnostic);
  const fix = new vscode.WorkspaceEdit();
  fix.delete(markdownUri, new vscode.Range(2, 0, 2, 1));
  assert.equal(await within(vscode.workspace.applyEdit(fix), 'Fix Markdown fixture'), true);
  assert.equal(await within(markdown.save(), 'Save fixed Markdown fixture'), true);
  await waitFor('markdownlint clears MD001', () => !hasDiagnostic());
  observations.markdown = 'MD001 cleared after save';

  observations.forwards = {};
  for (const [service, port, path] of [['app', 8080, '/health'], ['openobserve', 5080, '/healthz']]) {
    save({stage: `checking-${service}-http-forward`});
    const forwarded = await within(vscode.env.asExternalUri(vscode.Uri.parse(`http://127.0.0.1:${port}${path}`)),
      `Forward the ${service} port`);
    const url = new URL(forwarded.toString());
    assert.equal(url.protocol, 'http:');
    assert.ok(['127.0.0.1', 'localhost', '[::1]'].includes(url.hostname), 'Expected a local VS Code tunnel');
    await waitFor(`Healthy HTTP response from ${service} through the VS Code tunnel`, async () => {
      try {
        const response = await fetch(url, {redirect: 'error', signal: AbortSignal.timeout(3000)});
        return response.ok && (await response.json()).status === 'ok';
      } catch {
        return false;
      }
    });
    observations.forwards[service] = url.toString();
  }
};
