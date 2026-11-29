const vscode = require('vscode');
const fs = require('node:fs');
const assert = require('node:assert/strict');

exports.activate = context => {
  let running = false;
  const run = async () => {
    if (running || vscode.workspace.workspaceFolders?.[0]?.uri.fsPath !== '/home/student/lab') return;
    running = true;
    const started = Date.now();
    const report = {startedAt: new Date(started).toISOString(), observations: []};
    const save = stage => {
      report.stage = stage;
      report.seconds = (Date.now() - started) / 1000;
      const file = '/home/student/lab/.hover-probe-report.json';
      fs.writeFileSync(file + '.tmp', JSON.stringify(report, null, 2));
      fs.renameSync(file + '.tmp', file);
    };
    const within = (operation, milliseconds) => {
      let timer;
      return Promise.race([operation, new Promise((_, reject) => {
        timer = setTimeout(() => reject(new Error(`Hover request exceeded ${milliseconds}ms`)), milliseconds);
      })]).finally(() => clearTimeout(timer));
    };
    try {
      const uri = vscode.Uri.file('/home/student/lab/app/main.py');
      const document = await vscode.workspace.openTextDocument(uri);
      report.hoverSettings = {
        enabled: vscode.workspace.getConfiguration('editor', uri).get('hover.enabled'),
        delay: vscode.workspace.getConfiguration('editor', uri).get('hover.delay'),
      };
      report.pylanceActive = vscode.extensions.getExtension('ms-python.vscode-pylance')?.isActive;
      save('started');
      for (const [text, offset] of [['def database', 5], ['httpx.AsyncClient', 8], ['psycopg.AsyncConnection', 10]]) {
        const index = document.getText().indexOf(text);
        assert.ok(index >= 0, `Missing target ${text}`);
        const position = document.positionAt(index + offset);
        const before = Date.now();
        save('requesting-' + text);
        const result = await within(vscode.commands.executeCommand('vscode.executeHoverProvider', uri, position), 120000);
        const contents = (result || []).flatMap(hover => hover.contents.map(item => typeof item === 'string' ? item : item.value));
        report.observations.push({target: text, seconds: (Date.now() - before) / 1000, contents});
        assert.ok(contents.some(item => item.trim()), `Empty hover for ${text}`);
        save('received-' + text);
      }
      assert.ok(report.hoverSettings.enabled, 'Editor hover disabled');
      report.passed = true;
      save('complete');
    } catch (error) {
      report.passed = false;
      report.error = String(error.stack || error);
      save('failed');
    } finally {running = false;}
  };
  context.subscriptions.push(vscode.commands.registerCommand('unkernelLab.checkHover', run));
  const watcher = vscode.workspace.createFileSystemWatcher(new vscode.RelativePattern('/home/student/lab', '.run-hover-probe'));
  context.subscriptions.push(watcher, watcher.onDidCreate(run), watcher.onDidChange(run));
  void run();
};
