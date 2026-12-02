const assert = require('node:assert/strict');
const vscode = require('vscode');
const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

const targets = [
  ['def database', 'def ', 'database'],
  ['httpx.AsyncClient', 'httpx.', 'AsyncClient'],
  ['psycopg.AsyncConnection', 'psycopg.', 'AsyncConnection'],
];
const timeoutMs = 120_000;

exports.checkHover = async (document, observations, save, within) => {
  const editor = vscode.workspace.getConfiguration('editor', document);
  const enabled = editor.get('hover.enabled');
  const hover = {enabled, delay: editor.get('hover.delay'), timeoutMs, results: []};
  observations.hover = hover;
  assert.ok(enabled === true || enabled === 'on' || enabled === 'onKeyboardModifier',
    `Editor hover is disabled (hover.enabled: ${enabled})`);

  const text = document.getText();
  for (const [target, prefix, symbol] of targets) {
    const index = text.indexOf(target);
    assert.ok(index >= 0, `Missing hover target ${target}`);
    const position = document.positionAt(index + prefix.length + 1);
    const symbolPattern = new RegExp(`\\b${symbol}\\b`);
    const result = {target};
    hover.results.push(result);
    save({stage: 'requesting-hover', target});

    // Pylance can return empty or partial results while it starts indexing.
    const started = Date.now();
    const deadline = started + timeoutMs;
    while (Date.now() < deadline) {
      const response = await within(
        vscode.commands.executeCommand('vscode.executeHoverProvider', document.uri, position),
        `Hover request for ${target}`, deadline - Date.now());
      result.contents = (response ?? []).flatMap(item =>
        item.contents.map(content => typeof content === 'string' ? content : content.value));
      result.seconds = (Date.now() - started) / 1000;
      if (result.contents.some(content => symbolPattern.test(content))) {
        result.passed = true;
        break;
      }
      const remaining = deadline - Date.now();
      if (remaining > 0) await delay(Math.min(1000, remaining));
    }
    assert.ok(result.passed, `No hover content for ${target} within ${timeoutMs} ms`);
    save({stage: 'hover-received', target});
  }
};
