const assert = require('node:assert/strict');
const fs = require('node:fs');
const vscode = require('vscode');
const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

exports.run = async () => {
  const report = process.env.UNKERNEL_LAB_VSCODE_REPORT || '/tmp/unkernel-lab-vscode/result.json';
  const observations = {};
  const started = Date.now();
  const save = extra => {
    fs.writeFileSync(report + '.tmp', JSON.stringify({startedAt: new Date(started).toISOString(),
      seconds: (Date.now() - started) / 1000,
      ...observations, ...extra}, null, 2));
    fs.renameSync(report + '.tmp', report);
  };
  save({stage: 'test-started'});
  try {
    assert.equal(vscode.env.remoteName, 'ssh-remote');
    const root = vscode.workspace.workspaceFolders?.[0]?.uri;
    assert.equal(root?.scheme, 'vscode-remote');
    assert.equal(root.path, '/home/student/lab');
    observations.remote = root.toString();
    save({stage: 'remote-workspace'});
    const source = vscode.Uri.joinPath(root, 'app/main.py');
    // A UI extension's test runner can start before the remote provider connects.
    // Require remote file access before exercising editor operations.
    for (let attempt = 0; ; attempt++) {
      try {
        await vscode.workspace.fs.stat(source);
        break;
      } catch (error) {
        if (attempt >= 90) throw error;
        save({stage: 'waiting-for-remote-filesystem', lastError: String(error)});
        await delay(2000);
      }
    }
    observations.filesystemReadySeconds = (Date.now() - started) / 1000;
    const document = await vscode.workspace.openTextDocument(source);
    assert.equal(document.languageId, 'python');
    await vscode.window.showTextDocument(document);
    const marker = '# actual VS Code Remote-SSH edit probe';
    if (process.env.UNKERNEL_LAB_VSCODE_RECONNECT) {
      assert.ok(document.getText().includes(marker));
      observations.reconnect = true;
    } else {
      const edit = new vscode.WorkspaceEdit();
      edit.insert(source, new vscode.Position(document.lineCount, 0), '\n' + marker + '\n');
      assert.equal(await vscode.workspace.applyEdit(edit), true);
      assert.equal(await document.save(), true);
    }
    const saved = Buffer.from(await vscode.workspace.fs.readFile(source)).toString();
    assert.ok(saved.includes(marker));
    observations.edit = true;
    save({stage: 'remote-edit-saved'});
    const output = vscode.Uri.joinPath(root, '.editor-terminal-probe');
    await vscode.workspace.fs.delete(output).catch(error => {
      if (error.code !== 'FileNotFound') throw error;
    });
    const terminal = vscode.window.createTerminal({name: 'Unkernel acceptance'});
    terminal.show();
    const terminalCheck = 'import json, platform, subprocess; '
      + 'rows=[json.loads(line) for line in subprocess.check_output(["docker", "compose", "ps", "--format", "json"], cwd="/home/student/lab", text=True).splitlines()]; '
      + 'assert {row["Service"] for row in rows} == {"app", "caddy", "postgres", "openobserve"}, rows; '
      + 'assert all(row["State"] == "running" for row in rows), rows; '
      + 'print("editor-terminal-ok", platform.machine(), "compose-ok")';
    terminal.sendText("python3 -c '" + terminalCheck + "' > /home/student/lab/.editor-terminal-probe", true);
    for (let attempt = 0; ; attempt++) {
      try {
        const text = Buffer.from(await vscode.workspace.fs.readFile(output)).toString();
        assert.equal(text.trim(), 'editor-terminal-ok aarch64 compose-ok');
        break;
      } catch (error) {
        if (attempt >= 90) throw error;
        await delay(1000);
      }
    }
    observations.terminal = true;
    observations.compose = true;
    save({passed: true, stage: 'complete'});
    terminal.dispose();
  } catch (error) {
    save({passed: false, stage: 'failed', error: String(error.stack || error)});
    throw error;
  }
};
